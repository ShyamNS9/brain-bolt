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
        result = Quiz::AnswerService.new(
          user: current_user,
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
    end
  end
end
