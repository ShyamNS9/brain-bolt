module Quiz
  class MetricsService
    def initialize(user)
      @user = user
      @user_state = user.user_state
    end

    def call
      session = @user.active_session
      lifetime_logs = @user.answer_logs

      {
        current_session: session_metrics(session),
        lifetime: lifetime_metrics(lifetime_logs),
        user_state: user_state_metrics,
        leaderboard: Leaderboard::QueryService.user_ranks(@user)
      }
    end

    private

    def session_metrics(session)
      return nil unless session

      {
        session_id: session.id,
        session_score: session.session_score,
        questions_answered: session.questions_answered,
        correct_answers: session.correct_answers,
        accuracy: session.accuracy,
        max_streak: session.max_streak,
        max_difficulty: session.max_difficulty
      }
    end

    def lifetime_metrics(logs)
      total = logs.count
      correct = logs.where(correct: true).count

      {
        total_sessions: @user.quiz_sessions.count,
        total_questions: total,
        total_correct: correct,
        overall_accuracy: total.zero? ? 0.0 : (correct.to_f / total * 100).round(1),
        total_score: @user.leaderboard_score&.total_score || 0,
        max_streak_ever: @user_state.max_streak,
        difficulty_histogram: difficulty_histogram(logs)
      }
    end

    def user_state_metrics
      {
        current_difficulty: @user_state.current_difficulty,
        current_streak: @user_state.streak,
        max_streak: @user_state.max_streak,
        total_score: @user_state.total_score,
        state_version: @user_state.state_version
      }
    end

    def difficulty_histogram(logs)
      logs.group(:difficulty)
          .pluck(
            Arel.sql("difficulty"),
            Arel.sql("COUNT(*)"),
            Arel.sql("SUM(CASE WHEN correct THEN 1 ELSE 0 END)")
          )
          .map { |diff, total, correct_count| { difficulty: diff, total: total, correct: correct_count } }
    end
  end
end
