class AnswerLog < ApplicationRecord
  belongs_to :user
  belongs_to :quiz_session
  belongs_to :question

  validates :answer, presence: true
  validates :correct, inclusion: { in: [ true, false ] }
  validates :idempotency_key, presence: true, uniqueness: true
  validates :answered_at, presence: true
  validates :difficulty, inclusion: { in: 1..5 }
end
