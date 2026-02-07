module Quiz
  class NextQuestionService
    SESSION_TIMEOUT = 30.minutes

    def initialize(user)
      @user = user
      @user_state = user.user_state
    end

    def call
      session = find_or_create_session
      apply_streak_decay_if_needed

      question = select_question(session)

      if question.nil?
        return { error: :pool_exhausted, message: "No more questions available. Start a new session!" }
      end

      @user_state.update!(
        last_question_id: question.id,
        question_served_at: Time.current,
        last_answer_at: @user_state.last_answer_at || Time.current
      )

      session.update!(last_activity_at: Time.current)

      {
        session_id: session.id,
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

    def find_or_create_session
      session = @user.active_session

      if session.nil? || session.timed_out?
        session&.update!(ended_at: Time.current) if session&.timed_out?
        session = @user.quiz_sessions.create!(last_activity_at: Time.current)
      end

      session
    end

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

    def select_question(session)
      answered_ids = session.answered_question_ids
      target_difficulty = @user_state.current_difficulty

      question = pick_random_question(target_difficulty, answered_ids)
      return question if question

      # If no question at the target difficulty is available, try nearby difficulties with a certain offset pattern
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
