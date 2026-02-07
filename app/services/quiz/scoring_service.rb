module Quiz
  class ScoringService
    DIFFICULTY_MULTIPLIER = 10      # points per difficulty level
    STREAK_INCREMENT = 0.1          # multiplier increase per streak step
    MAX_STREAK_FOR_MULTIPLIER = 10  # streak cap for multiplier calculation
    MAX_MULTIPLIER = 2.0

    # Returns { score_delta:, streak_multiplier: }
    def self.calculate(difficulty:, streak:, correct:)
      return { score_delta: 0.0, streak_multiplier: 1.0 } unless correct

      base_score = difficulty * DIFFICULTY_MULTIPLIER
      multiplier = compute_streak_multiplier(streak)
      score_delta = (base_score * multiplier).round(2)

      { score_delta: score_delta, streak_multiplier: multiplier }
    end

    def self.compute_streak_multiplier(streak)
      effective_streak = [ streak, MAX_STREAK_FOR_MULTIPLIER ].min
      [ 1.0 + (STREAK_INCREMENT * effective_streak), MAX_MULTIPLIER ].min
    end
  end
end
