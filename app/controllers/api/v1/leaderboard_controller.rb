module Api
  module V1
    class LeaderboardController < BaseController
      rate_limit to: 30, within: 1.minute,
                 with: -> { render json: { error: "Rate limited. Slow down." }, status: :too_many_requests }

      # GET /v1/leaderboard — HTML page with both leaderboards
      def index
        @top_scores = Leaderboard::QueryService.top_scores(limit: 20)
        @top_streaks = Leaderboard::QueryService.top_streaks(limit: 20)
        @user_ranks = Leaderboard::QueryService.user_ranks(current_user)
      end

      # GET /v1/leaderboard/score
      def score
        limit = [ params.fetch(:limit, 10).to_i, 50 ].min
        render json: {
          leaderboard: Leaderboard::QueryService.top_scores(limit: limit),
          your_rank: LeaderboardScore.rank_for(current_user)
        }
      end

      # GET /v1/leaderboard/streak
      def streak
        limit = [ params.fetch(:limit, 10).to_i, 50 ].min
        render json: {
          leaderboard: Leaderboard::QueryService.top_streaks(limit: limit),
          your_rank: LeaderboardStreak.rank_for(current_user)
        }
      end
    end
  end
end
