module Leaderboard
  class UpdateService
    def self.call(user:)
      lifetime_score = user.quiz_sessions.sum(:session_score)
      lifetime_max_streak = user.user_state.max_streak

      user.leaderboard_score.update!(total_score: lifetime_score)
      user.leaderboard_streak.update!(max_streak: lifetime_max_streak)
    end
  end
end
