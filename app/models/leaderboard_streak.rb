class LeaderboardStreak < ApplicationRecord
  belongs_to :user

  scope :top, ->(n = 10) { order(max_streak: :desc).limit(n) }

  def self.rank_for(user)
    streak = find_by(user: user)&.max_streak || 0
    where("max_streak > ?", streak).count + 1
  end
end
