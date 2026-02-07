module Api
  module V1
    class QuizController < BaseController
      rate_limit to: 60, within: 1.minute, only: :next_question,
                 with: -> { render json: { error: "Rate limited. Slow down." }, status: :too_many_requests }

      rate_limit to: 30, within: 1.minute, only: :answer,
                 with: -> { render json: { error: "Too many answers. Slow down." }, status: :too_many_requests }

      # GET /v1/quiz — renders the play page (HTML)
      def play
        @result = Quiz::NextQuestionService.new(current_user).call
        if @result[:error]
          flash[:alert] = @result[:message]
          redirect_to root_path
        end
      end

      # GET /v1/quiz/next
      def next_question
        result = Quiz::NextQuestionService.new(current_user).call

        if result[:error]
          render json: result, status: :unprocessable_entity
        else
          render json: result
        end
      end

      # POST /v1/quiz/answer
      def answer
        session = current_user.active_session

        unless session
          render json: { error: :no_session, message: "No active session" }, status: :unprocessable_entity
          return
        end

        result = Quiz::AnswerService.new(
          user: current_user,
          session: session,
          question_id: params[:question_id],
          selected_answer: params[:selected_answer],
          idempotency_key: params[:idempotency_key]
        ).call

        if result[:error]
          status = result[:error] == :conflict ? :conflict : :unprocessable_entity
          render json: result, status: status
        else
          render json: result
        end
      end

      # GET /v1/quiz/metrics
      def metrics
        @metrics = Quiz::MetricsService.new(current_user).call
        respond_to do |format|
          format.html
          format.json { render json: @metrics }
        end
      end

      # POST /v1/quiz/new_session
      def new_session
        current_session = current_user.active_session
        current_session&.update!(ended_at: Time.current)

        current_user.user_state.update!(current_difficulty: 2)

        result = Quiz::NextQuestionService.new(current_user).call
        render json: result
      end
    end
  end
end
