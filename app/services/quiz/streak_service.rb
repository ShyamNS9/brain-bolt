module Quiz
  class StreakService
    DECAY_PER_DAY = 1  # streak points lost per day of inactivity

    # Update streak based on answer correctness
    # Returns { new_streak:, new_max_streak: }
    def self.update(current_streak:, max_streak:, correct:)
      if correct
        new_streak = current_streak + 1
        new_max = [ max_streak, new_streak ].max
      else
        new_streak = 0
        new_max = max_streak
      end

      { new_streak: new_streak, new_max_streak: new_max }
    end

    # Apply day-based decay: streak loses 1 per calendar day of inactivity
    # Same calendar day = no decay (grace period)
    def self.apply_decay(current_streak:, last_answer_at:)
      return current_streak if current_streak.zero?
      return current_streak if last_answer_at.nil?

      days_absent = (Date.current - last_answer_at.to_date).to_i
      return current_streak if days_absent <= 0

      decay_amount = days_absent * DECAY_PER_DAY
      [ current_streak - decay_amount, 0 ].max
    end
  end
end
