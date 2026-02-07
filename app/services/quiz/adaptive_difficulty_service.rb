module Quiz
  class AdaptiveDifficultyService
    MIN_DIFFICULTY = 1
    MAX_DIFFICULTY = 5

    # Returns the new difficulty level (integer 1-5)
    def self.next_difficulty(current_difficulty:, correct:)
      if correct
        [ current_difficulty + 1, MAX_DIFFICULTY ].min
      else
        [ current_difficulty - 1, MIN_DIFFICULTY ].max
      end
    end
  end
end
