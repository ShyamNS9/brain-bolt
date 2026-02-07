class QuizSession < ApplicationRecord
  belongs_to :user
  has_many :answer_logs, dependent: :destroy

  SESSION_TIMEOUT = 30.minutes

  scope :active, -> { where(ended_at: nil) }
  scope :for_user, ->(user) { where(user: user) }

  def active?
    ended_at.nil?
  end

  def timed_out?
    last_activity_at.present? && last_activity_at < SESSION_TIMEOUT.ago
  end

  def accuracy
    return 0.0 if questions_answered.zero?
    (correct_answers.to_f / questions_answered * 100).round(1)
  end

  def answered_question_ids
    answer_logs.pluck(:question_id)
  end
end
