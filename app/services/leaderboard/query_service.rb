module Leaderboard
  class QueryService
    DEFAULT_LIMIT = 10
    CACHE_TTL = 30.seconds

    def self.top_scores(limit: DEFAULT_LIMIT)
      Rails.cache.fetch("leaderboard:top_scores:#{limit}", expires_in: CACHE_TTL) do
        LeaderboardScore.top(limit)
                        .includes(:user)
                        .each_with_index.map do |ls, i|
          { rank: i + 1, username: ls.user.username, total_score: ls.total_score }
        end
      end
    end

    def self.top_streaks(limit: DEFAULT_LIMIT)
      Rails.cache.fetch("leaderboard:top_streaks:#{limit}", expires_in: CACHE_TTL) do
        LeaderboardStreak.top(limit)
                         .includes(:user)
                         .each_with_index.map do |ls, i|
          { rank: i + 1, username: ls.user.username, max_streak: ls.max_streak }
        end
      end
    end

    def self.user_ranks(user)
      {
        score_rank: LeaderboardScore.rank_for(user),
        streak_rank: LeaderboardStreak.rank_for(user)
      }
    end

    def self.bust_cache!
      Rails.cache.delete_matched("leaderboard:top_*")
    end
  end
end
