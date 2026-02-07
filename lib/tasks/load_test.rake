namespace :load_test do
  desc "Create test users for load testing"
  task seed_users: :environment do
    count = ENV.fetch("COUNT", 50).to_i
    password = "loadtest123"

    count.times do |i|
      email = "loadtest#{i}@example.com"
      username = "loaduser#{i}"

      User.find_or_create_by!(email: email) do |u|
        u.username = username
        u.password = password
        u.password_confirmation = password
      end
    end

    puts "Created #{count} test users (loadtest0@example.com .. loadtest#{count - 1}@example.com)"
    puts "Password: #{password}"
  end

  desc "Clean up test users and their data"
  task cleanup: :environment do
    users = User.where("email LIKE ?", "loadtest%@example.com")
    count = users.count
    user_ids = users.pluck(:id)

    AnswerLog.where(user_id: user_ids).delete_all
    QuizSession.where(user_id: user_ids).delete_all
    UserState.where(user_id: user_ids).delete_all
    LeaderboardScore.where(user_id: user_ids).delete_all
    LeaderboardStreak.where(user_id: user_ids).delete_all
    users.delete_all

    puts "Cleaned up #{count} test users and all associated data."
  end
end
