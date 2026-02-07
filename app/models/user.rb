class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :rememberable, :validatable

  has_one  :user_state, dependent: :destroy
  has_many :quiz_sessions, dependent: :destroy
  has_many :answer_logs, dependent: :destroy
  has_one  :leaderboard_score, dependent: :destroy
  has_one  :leaderboard_streak, dependent: :destroy

  validates :username, presence: true,
                       uniqueness: { case_sensitive: false },
                       length: { minimum: 3, maximum: 20 },
                       format: { with: /\A[a-zA-Z0-9_]+\z/,
                                 message: "only allows letters, numbers, and underscores" }

  after_create :initialize_user_records

  def active_session
    quiz_sessions.where(ended_at: nil).order(created_at: :desc).first
  end

  private

  def initialize_user_records
    create_user_state!
    create_leaderboard_score!
    create_leaderboard_streak!
  end
end
