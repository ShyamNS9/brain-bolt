module Quiz
  class NextQuestionService
    def initialize(user)
      @user = user
      @user_state = user.user_state
    end

    def call
      apply_streak_decay_if_needed

      question = select_question

      if question.nil?
        return { error: :pool_exhausted, message: "You've answered all available questions. Come back later for new ones!" }
      end

      @user_state.update!(
        last_question_id: question.id,
        question_served_at: Time.current,
        last_answer_at: @user_state.last_answer_at || Time.current
      )

      {
        question_id: question.id,
        difficulty: question.difficulty,
        prompt: question.prompt,
        choices: question.choices.shuffle,
        current_score: @user_state.total_score,
        current_streak: @user_state.streak,
        current_difficulty: @user_state.current_difficulty,
        max_streak: @user_state.max_streak,
        state_version: @user_state.state_version
      }
    end

    private

    def apply_streak_decay_if_needed
      return if @user_state.streak.zero?
      return if @user_state.last_answer_at.nil?

      decayed_streak = StreakService.apply_decay(
        current_streak: @user_state.streak,
        last_answer_at: @user_state.last_answer_at
      )

      if decayed_streak != @user_state.streak
        @user_state.update!(streak: decayed_streak)
      end
    end

    def select_question
      answered_ids = @user.answer_logs.pluck(:question_id)
      target_difficulty = @user_state.current_difficulty

      question = pick_random_question(target_difficulty, answered_ids)
      return question if question

      [ 1, -1, 2, -2, 3, -3, 4, -4 ].each do |offset|
        adj_difficulty = target_difficulty + offset
        next unless adj_difficulty.between?(1, 5)

        question = pick_random_question(adj_difficulty, answered_ids)
        return question if question
      end

      nil
    end

    def pick_random_question(difficulty, exclude_ids)
      Question.at_difficulty(difficulty)
              .excluding_ids(exclude_ids)
              .order("RANDOM()")
              .first
    end
  end
end
