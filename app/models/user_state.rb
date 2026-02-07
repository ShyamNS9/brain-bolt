class UserState < ApplicationRecord
  belongs_to :user
  belongs_to :last_question, class_name: "Question", optional: true

  validates :current_difficulty, inclusion: { in: 1..5 }
  validates :streak, numericality: { greater_than_or_equal_to: 0 }
  validates :max_streak, numericality: { greater_than_or_equal_to: 0 }
  validates :total_score, numericality: { greater_than_or_equal_to: 0 }
end
