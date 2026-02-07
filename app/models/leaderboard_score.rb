class LeaderboardScore < ApplicationRecord
  belongs_to :user

  scope :top, ->(n = 10) { order(total_score: :desc).limit(n) }

  def self.rank_for(user)
    score = find_by(user: user)&.total_score || 0
    where("total_score > ?", score).count + 1
  end
end
