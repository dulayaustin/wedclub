require 'rails_helper'

RSpec.describe EventMember, type: :model do
  subject { create(:event_member) }

  it { should belong_to(:event) }
  it { should belong_to(:user) }
  it { should validate_uniqueness_of(:user_id).scoped_to(:event_id) }
end
