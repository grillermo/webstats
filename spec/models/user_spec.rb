require "rails_helper"

RSpec.describe User, type: :model do
  describe "validations" do
    subject { build(:user) }

    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_uniqueness_of(:email).case_insensitive }
    it { is_expected.to validate_presence_of(:password) }
  end

  describe "devise modules" do
    it "includes only database_authenticatable, rememberable, and validatable" do
      expected_modules = [:database_authenticatable, :rememberable, :validatable]
      expect(User.devise_modules).to match_array(expected_modules)
    end
  end
end
