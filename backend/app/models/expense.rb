class Expense < ApplicationRecord
  belongs_to :category

  # Most recent expenses first, ordered by the date the expense occurred.
  scope :recent_first, -> { order(date: :desc, created_at: :desc) }

  # Expenses whose expense date falls within the given calendar month.
  scope :for_month, ->(year, month) {
    start_date = Date.new(year, month, 1)
    where(date: start_date..start_date.end_of_month)
  }
end
