class Question < ApplicationRecord
  validates :difficulty, presence: true, inclusion: { in: 1..5 }
  validates :prompt, presence: true
  validates :choices, presence: true
  validates :correct_answer, presence: true

  validate :correct_answer_in_choices
  validate :exactly_four_choices

  before_validation :compute_answer_hash, if: -> { correct_answer.present? && correct_answer_hash.blank? }

  scope :at_difficulty, ->(level) { where(difficulty: level) }
  scope :excluding_ids, ->(ids) { ids.present? ? where.not(id: ids) : all }

  private

  def exactly_four_choices
    errors.add(:choices, "must have exactly 4 options") unless choices.is_a?(Array) && choices.size == 4
  end

  def correct_answer_in_choices
    return unless choices.is_a?(Array)
    errors.add(:correct_answer, "must be one of the choices") unless choices.include?(correct_answer)
  end

  def compute_answer_hash
    self.correct_answer_hash = Digest::SHA256.hexdigest(correct_answer)
  end
end
