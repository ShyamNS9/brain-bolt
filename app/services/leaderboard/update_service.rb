module Leaderboard
  class UpdateService
    def self.call(user:)
      user.leaderboard_score.update!(total_score: user.user_state.total_score)
      user.leaderboard_streak.update!(max_streak: user.user_state.max_streak)
      QueryService.bust_cache!
    end
  end
end
