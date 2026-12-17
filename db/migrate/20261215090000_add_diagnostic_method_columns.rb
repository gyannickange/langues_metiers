# Columns for the affinity-first diagnostic method (plan 2026-12-15-methode-calcul-diagnostic).
# Nullable columns or constant defaults only: no table rewrite, and the previous code version
# keeps working against this schema during the deploy. if_not_exists makes a re-run safe.
class AddDiagnosticMethodColumns < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :priority, :string, if_not_exists: true
    add_column :diagnostics, :skill_levels, :jsonb, default: {}, null: false, if_not_exists: true
    add_column :diagnostics, :feedback, :string, if_not_exists: true
    add_column :diagnostics, :feedback_at, :datetime, if_not_exists: true
    add_column :careers, :reverse_affirmation_indexes, :jsonb, default: [], null: false, if_not_exists: true
    add_column :skills, :situation, :text, if_not_exists: true
  end
end
