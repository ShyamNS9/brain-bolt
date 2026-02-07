module Leaderboard
  class QueryService
    DEFAULT_LIMIT = 10

    def self.top_scores(limit: DEFAULT_LIMIT)
      LeaderboardScore.top(limit)
                      .includes(:user)
                      .each_with_index.map do |ls, i|
        { rank: i + 1, username: ls.user.username, total_score: ls.total_score }
      end
    end

    def self.top_streaks(limit: DEFAULT_LIMIT)
      LeaderboardStreak.top(limit)
                       .includes(:user)
                       .each_with_index.map do |ls, i|
        { rank: i + 1, username: ls.user.username, max_streak: ls.max_streak }
      end
    end

    def self.user_ranks(user)
      {
        score_rank: LeaderboardScore.rank_for(user),
        streak_rank: LeaderboardStreak.rank_for(user)
      }
    end
  end
end
