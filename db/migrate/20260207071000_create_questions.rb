class CreateQuestions < ActiveRecord::Migration[7.2]
  def change
    create_table :questions do |t|
      t.integer :difficulty,          null: false  # 1-5
      t.text    :prompt,              null: false
      t.jsonb   :choices,             null: false  # ["choice_a", "choice_b", "choice_c", "choice_d"]
      t.string  :correct_answer,      null: false  # plaintext, server-side only
      t.string  :correct_answer_hash, null: false  # SHA256 hash per doc spec
      t.jsonb   :tags,                default: []  # ["science", "physics"] - per doc spec

      t.timestamps
    end

    add_index :questions, :difficulty
    add_index :questions, [:difficulty, :id]
  end
end
