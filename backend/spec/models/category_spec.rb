require 'rails_helper'

RSpec.describe Category, type: :model do
  describe "associations" do
    it { should have_many(:expenses).dependent(:destroy) }
  end

  describe "validations" do
    subject { build(:category) }

    it { should validate_presence_of(:name) }
    it { should validate_uniqueness_of(:name).case_insensitive }
    it { should validate_length_of(:name).is_at_most(100) }
  end

  describe "name normalization" do
    it "strips leading and trailing whitespace" do
      category = Category.create!(name: "  Gifts  ")

      expect(category.name).to eq("Gifts")
    end

    it "treats a whitespace-only name as blank" do
      category = Category.new(name: "   ")

      expect(category).not_to be_valid
      expect(category.errors[:name]).to include("can't be blank")
    end
  end
end
