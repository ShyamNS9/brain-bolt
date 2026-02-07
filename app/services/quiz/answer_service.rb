module Quiz
  class AnswerService
    MINIMUM_RESPONSE_TIME_MS = 2000
    HARD_QUESTION_FLAG_THRESHOLD_MS = 3000

    def initialize(user:, session:, question_id:, selected_answer:, idempotency_key:)
      @user = user
      @session = session
      @user_state = user.user_state
      @question_id = question_id
      @selected_answer = selected_answer
      @idempotency_key = idempotency_key
    end

    def call
      # 1. Idempotency check — return cached result if already processed
      existing = AnswerLog.find_by(idempotency_key: @idempotency_key)
      return build_idempotent_response(existing) if existing

      # 2. Validate question matches what was served
      question = Question.find_by(id: @question_id)
      return error_response(:not_found, "Question not found") unless question

      unless @user_state.last_question_id == question.id
        return error_response(:question_mismatch, "This question was not served to you")
      end

      # 3. Validate session is active
      unless @session.active?
        return error_response(:session_ended, "Session has ended")
      end

      # 4. Validate answer is one of the choices
      unless question.choices.include?(@selected_answer)
        return error_response(:invalid_answer, "Answer must be one of the provided choices")
      end

      # 5. Calculate response time
      response_time_ms = calculate_response_time

      # 6. Evaluate correctness
      correct = (@selected_answer == question.correct_answer)

      # 7. Update streak
      streak_result = StreakService.update(
        current_streak: @user_state.streak,
        max_streak: @user_state.max_streak,
        correct: correct
      )

      # 8. Calculate score (using NEW streak value for correct answers)
      scoring_result = ScoringService.calculate(
        difficulty: @user_state.current_difficulty,
        streak: streak_result[:new_streak],
        correct: correct
      )

      # 9. Compute new difficulty
      new_difficulty = AdaptiveDifficultyService.next_difficulty(
        current_difficulty: @user_state.current_difficulty,
        correct: correct
      )

      # 10. Flag suspicious answers
      flagged = should_flag?(response_time_ms, @user_state.current_difficulty, correct)

      # 11. Execute all updates in a single transaction
      ActiveRecord::Base.transaction do
        AnswerLog.create!(
          user: @user,
          quiz_session: @session,
          question: question,
          difficulty: @user_state.current_difficulty,
          answer: @selected_answer,
          correct: correct,
          score_delta: scoring_result[:score_delta],
          streak_at_answer: streak_result[:new_streak],
          streak_multiplier: scoring_result[:streak_multiplier],
          idempotency_key: @idempotency_key,
          response_time_ms: response_time_ms,
          flagged: flagged,
          answered_at: Time.current
        )

        # Update user_state (global state per doc spec)
        @user_state.update!(
          current_difficulty: new_difficulty,
          streak: streak_result[:new_streak],
          max_streak: streak_result[:new_max_streak],
          total_score: @user_state.total_score + scoring_result[:score_delta],
          last_question_id: nil,
          question_served_at: nil,
          last_answer_at: Time.current,
          state_version: @user_state.state_version + 1
        )

        # Update session-level stats
        @session.update!(
          session_score: @session.session_score + scoring_result[:score_delta],
          questions_answered: @session.questions_answered + 1,
          correct_answers: @session.correct_answers + (correct ? 1 : 0),
          max_streak: [ @session.max_streak, streak_result[:new_streak] ].max,
          max_difficulty: [ @session.max_difficulty, new_difficulty ].max,
          last_activity_at: Time.current
        )

        # Update leaderboards
        Leaderboard::UpdateService.call(user: @user)
      end

      # 12. Build response
      {
        correct: correct,
        correct_answer: question.correct_answer,
        score_delta: scoring_result[:score_delta],
        streak_multiplier: scoring_result[:streak_multiplier],
        new_difficulty: new_difficulty,
        new_streak: streak_result[:new_streak],
        max_streak: streak_result[:new_max_streak],
        total_score: @user_state.reload.total_score,
        session_score: @session.reload.session_score,
        questions_answered: @session.questions_answered,
        accuracy: @session.accuracy,
        leaderboard_rank_score: LeaderboardScore.rank_for(@user),
        leaderboard_rank_streak: LeaderboardStreak.rank_for(@user),
        state_version: @user_state.state_version,
        flagged: flagged
      }

    rescue ActiveRecord::RecordNotUnique
      # Race condition: another thread inserted with same idempotency_key
      existing = AnswerLog.find_by!(idempotency_key: @idempotency_key)
      build_idempotent_response(existing)
    end

    private

    def calculate_response_time
      return nil unless @user_state.question_served_at
      ((Time.current - @user_state.question_served_at) * 1000).to_i
    end

    def should_flag?(response_time_ms, difficulty, correct)
      return false unless response_time_ms && correct
      return true if response_time_ms < MINIMUM_RESPONSE_TIME_MS
      return true if difficulty >= 4 && response_time_ms < HARD_QUESTION_FLAG_THRESHOLD_MS
      false
    end

    def build_idempotent_response(answer_log)
      user_state = answer_log.user.user_state
      session = answer_log.quiz_session

      {
        correct: answer_log.correct,
        correct_answer: answer_log.question.correct_answer,
        score_delta: answer_log.score_delta,
        streak_multiplier: answer_log.streak_multiplier,
        new_difficulty: user_state.current_difficulty,
        new_streak: user_state.streak,
        max_streak: user_state.max_streak,
        total_score: user_state.total_score,
        session_score: session.session_score,
        questions_answered: session.questions_answered,
        accuracy: session.accuracy,
        leaderboard_rank_score: LeaderboardScore.rank_for(answer_log.user),
        leaderboard_rank_streak: LeaderboardStreak.rank_for(answer_log.user),
        state_version: user_state.state_version,
        idempotent: true
      }
    end

    def error_response(code, message)
      { error: code, message: message }
    end
  end
end
