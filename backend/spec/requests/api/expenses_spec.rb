require 'rails_helper'

RSpec.describe "Api::Expenses", type: :request do
  let!(:food_category) { Category.create!(name: "Food") }
  let!(:transport_category) { Category.create!(name: "Transport") }

  describe "GET /api/expenses" do
  let!(:expense1) { Expense.create!(description: "Lunch", amount: 100.00, category: food_category, date: Date.today) }
  let!(:expense2) { Expense.create!(description: "Taxi", amount: 50.00, category: transport_category, date: Date.today) }

    it "returns all expenses with category information" do
      get "/api/expenses"

      expect(response).to have_http_status(:success)
      json = JSON.parse(response.body)
      expect(json.length).to eq(2)
    end

    it "returns expenses in descending order by expense date, not creation time" do
     
      # Ordering must follow date, not created_at.
      newer_expense = Expense.create!(description: "New groceries", amount: 40.00, category: food_category, date: Date.today)
      older_expense = Expense.create!(description: "Old groceries", amount: 30.00, category: food_category, date: 1.week.ago.to_date)

      get "/api/expenses"

      json = JSON.parse(response.body)
      ids_in_order = json.map { |expense| expense["id"] }
      expect(ids_in_order.index(newer_expense.id)).to be < ids_in_order.index(older_expense.id)
    end

    it "puts a newly created expense with today's date at the top of the list, even though existing expenses were created earlier" do
      # Reproduces BUG-001: adding an expense dated today should surface it first,
      # ahead of existing expenses that also happen to be dated today.
      newly_added = Expense.create!(description: "Just added", amount: 20.00, category: food_category, date: Date.today)

      get "/api/expenses"

      json = JSON.parse(response.body)
      expect(json.first["id"]).to eq(newly_added.id)
    end
  end

  describe "GET /api/expenses with year/month filter" do
    it "filters by the expense date, not the creation timestamp" do
      # Dated in February but created in January: must be INCLUDED in a
      # February query, even though its created_at falls outside February.
      dated_in_february = Expense.create!(
        description: "Created in January, dated in February",
        amount: 10.00,
        category: food_category,
        date: Date.new(2026, 2, 1),
        created_at: Date.new(2026, 1, 15)
      )

      # Dated in January but created in February: must be EXCLUDED from a
      # February query, even though its created_at falls inside February.
      Expense.create!(
        description: "Created in February, dated in January",
        amount: 10.00,
        category: food_category,
        date: Date.new(2026, 1, 20),
        created_at: Date.new(2026, 2, 5)
      )

      get "/api/expenses", params: { year: 2026, month: 2 }

      json = JSON.parse(response.body)
      ids = json.map { |expense| expense["id"] }
      expect(ids).to contain_exactly(dated_in_february.id)
    end
  end

  describe "POST /api/expenses" do
    context "with valid parameters" do
      let(:valid_params) do
        {
          expense: {
            description: "Team Lunch",
            amount: 150.50,
            category_id: food_category.id,
            date: Date.today
          }
        }
      end

      it "creates a new expense" do
        expect {
          post "/api/expenses", params: valid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
        json = JSON.parse(response.body)
        expect(json["description"]).to eq("Team Lunch")
        expect(json["amount"]).to eq("150.5")
      end
    end

    context "with invalid parameters" do
      it "with negative amounts" do
        invalid_params = {
          expense: {
            description: "Invalid expense",
            amount: -100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "with empty descriptions" do
        invalid_params = {
          expense: {
            description: "",
            amount: 100.00,
            category_id: food_category.id,
            date: Date.today
          }
        }

        expect {
          post "/api/expenses", params: invalid_params, as: :json
        }.to change(Expense, :count).by(1)

        expect(response).to have_http_status(:created)
      end
    end
  end
end
