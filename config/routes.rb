Rails.application.routes.draw do
  devise_for :users

  root "pages#home"

  # All routes under /v1
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      # HTML pages
      get  "quiz",         to: "quiz#play",    as: :quiz_play, defaults: { format: :html }
      get  "quiz/metrics", to: "quiz#metrics", as: :quiz_metrics, defaults: { format: :html }
      get  "leaderboard",  to: "leaderboard#index", as: :leaderboard, defaults: { format: :html }

      # JSON API
      get  "quiz/next",        to: "quiz#next_question"
      post "quiz/answer",      to: "quiz#answer"
      post "quiz/new_session", to: "quiz#new_session"

      get "leaderboard/score",  to: "leaderboard#score"
      get "leaderboard/streak", to: "leaderboard#streak"
    end
  end

  # Short aliases: /v1/* -> /api/v1/*
  scope "/v1", module: "api/v1" do
    get  "quiz",            to: "quiz#play",          as: :v1_quiz_play, defaults: { format: :html }
    get  "quiz/next",       to: "quiz#next_question",  as: :v1_quiz_next
    post "quiz/answer",     to: "quiz#answer",         as: :v1_quiz_answer
    get  "quiz/metrics",    to: "quiz#metrics",        as: :v1_quiz_metrics, defaults: { format: :html }
    post "quiz/new_session", to: "quiz#new_session",   as: :v1_quiz_new_session

    get "leaderboard",        to: "leaderboard#index",  as: :v1_leaderboard, defaults: { format: :html }
    get "leaderboard/score",  to: "leaderboard#score",  as: :v1_leaderboard_score
    get "leaderboard/streak", to: "leaderboard#streak", as: :v1_leaderboard_streak
  end

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end
