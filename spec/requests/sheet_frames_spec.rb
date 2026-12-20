require "rails_helper"

RSpec.describe "Sheet frame panels", type: :request do
  include Devise::Test::IntegrationHelpers

  let(:user)     { create(:user) }
  let!(:account) { create(:account, :business).tap { |record| record.account_users.create!(user: user, owner: true) } }
  let!(:event)   { create(:event, account: account) }

  let!(:event_supplier)   { create(:event_supplier, :booked, event: event) }
  let!(:event_venue)      { create(:event_venue, :booked, event: event, booked_at: Time.current) }
  let!(:guest)            { create(:guest, event: event) }
  let!(:guest_category)   { event.guest_categories.first || create(:guest_category, event: event) }
  let!(:guest_group)      { create(:guest_group, event: event) }
  let!(:supplier_category) { event.supplier_categories.first }
  let!(:entourage_tag)    { event.entourage_tags.first }
  let(:checklist)         { event.checklists.first }
  let!(:checklist_group)  { create(:checklist_group, checklist: checklist) }
  let!(:checklist_item)   { create(:checklist_item, checklist: checklist) }
  let!(:budget_item)      { create(:budget_item, event: event) }

  before do
    sign_in user
    post account_session_path, params: { account_id: account.id }
  end

  def panels
    {
      "event supplier edit"     => [ new_event_supplier_path, Views::EventSuppliers::Form.frame_id(EventSupplier.new) ],
      "event supplier new"      => [ edit_event_supplier_path(event_supplier), Views::EventSuppliers::Form.frame_id(event_supplier) ],
      "supplier contract"       => [ event_supplier_contracts_path(event_supplier), Views::Shared::ContractForm.frame_id(event_supplier) ],
      "supplier payment terms"  => [ event_supplier_payment_terms_path(event_supplier), Views::Shared::PaymentTermsList.frame_id(event_supplier) ],
      "supplier packages"       => [ event_supplier_packages_path(event_supplier), Views::Shared::PackagesForm.frame_id(event_supplier) ],
      "supplier contacts"       => [ event_supplier_contact_persons_path(event_supplier), Views::Shared::ContactPersonsList.frame_id(event_supplier) ],
      "event venue new"         => [ new_event_venue_path, Views::EventVenues::Form.frame_id(EventVenue.new) ],
      "event venue edit"        => [ edit_event_venue_path(event_venue), Views::EventVenues::Form.frame_id(event_venue) ],
      "venue contract"          => [ event_venue_contracts_path(event_venue), Views::Shared::ContractForm.frame_id(event_venue) ],
      "venue payment terms"     => [ event_venue_payment_terms_path(event_venue), Views::Shared::PaymentTermsList.frame_id(event_venue) ],
      "venue packages"          => [ event_venue_packages_path(event_venue), Views::Shared::PackagesForm.frame_id(event_venue) ],
      "venue contacts"          => [ event_venue_contact_persons_path(event_venue), Views::Shared::ContactPersonsList.frame_id(event_venue) ],
      "guest new"               => [ new_guest_path, Views::Guests::Form.frame_id(Guest.new) ],
      "guest edit"              => [ edit_guest_path(guest), Views::Guests::Form.frame_id(guest) ],
      "guest tags edit"         => [ edit_guest_entourage_tags_path(guest, placement: "mobile"), Views::Guests::EntourageTagsForm.frame_id(guest, "mobile") ],
      "guest tags display"      => [ guest_entourage_tags_path(guest, placement: "desktop"), Views::Guests::EntourageTagsForm.frame_id(guest, "desktop") ],
      "guest group new"         => [ new_guest_group_path, Views::GuestGroups::Form.frame_id(GuestGroup.new) ],
      "guest group edit"        => [ edit_guest_group_path(guest_group), Views::GuestGroups::Form.frame_id(guest_group) ],
      "guest group add guest"   => [ guest_group_guests_path(guest_group), Views::GuestGroups::AddGuestPanel.frame_id(guest_group) ],
      "guest group leader"      => [ edit_guest_group_leader_path(guest_group), Views::GuestGroups::LeaderForm.frame_id(guest_group) ],
      "guest category new"      => [ new_guest_category_path, Views::GuestCategories::Form.frame_id(GuestCategory.new) ],
      "guest category edit"     => [ edit_guest_category_path(guest_category), Views::GuestCategories::Form.frame_id(guest_category) ],
      "entourage tag new"       => [ new_entourage_tag_path, Views::EntourageTags::Form.frame_id(EntourageTag.new) ],
      "entourage tag edit"      => [ edit_entourage_tag_path(entourage_tag), Views::EntourageTags::Form.frame_id(entourage_tag) ],
      "entourage tag color"     => [ edit_entourage_tag_color_path(entourage_tag), Views::EntourageTags::ColorForm.frame_id(entourage_tag) ],
      "supplier category new"   => [ new_supplier_category_path, Views::SupplierCategories::Form.frame_id(SupplierCategory.new) ],
      "supplier category edit"  => [ edit_supplier_category_path(supplier_category), Views::SupplierCategories::Form.frame_id(supplier_category) ],
      "checklist new"           => [ new_checklist_path, Views::Checklists::Form.frame_id(Checklist.new) ],
      "checklist edit"          => [ edit_checklist_path(checklist), Views::Checklists::Form.frame_id(checklist) ],
      "checklist group new"     => [ new_checklist_checklist_group_path(checklist), Views::ChecklistGroups::Form.frame_id(checklist: checklist, checklist_group: ChecklistGroup.new) ],
      "checklist group edit"    => [ edit_checklist_group_path(checklist_group), Views::ChecklistGroups::Form.frame_id(checklist: checklist, checklist_group: checklist_group) ],
      "checklist item new"      => [ new_checklist_checklist_item_path(checklist), Views::ChecklistItems::Form.frame_id(checklist: checklist, checklist_item: ChecklistItem.new) ],
      "checklist item in group" => [ new_checklist_checklist_item_path(checklist, checklist_group_id: checklist_group.id), Views::ChecklistItems::Form.group_frame_id(checklist_group) ],
      "checklist item edit"     => [ edit_checklist_item_path(checklist_item), Views::ChecklistItems::Form.frame_id(checklist: checklist, checklist_item: checklist_item) ],
      "budget item new"         => [ new_budget_item_path, Views::BudgetItems::Form.frame_id(BudgetItem.new) ],
      "budget item edit"        => [ edit_budget_item_path(budget_item), Views::BudgetItems::Form.frame_id(budget_item) ],
      "total budget"            => [ edit_budget_plan_path, Views::BudgetPlans::TotalBudgetForm.frame_id ],
      "event edit"              => [ edit_event_path(event), Views::Events::Form.frame_id(event) ],
      "event new"               => [ new_event_path, Views::Events::Form.frame_id(Event.new) ],
      "event team"              => [ event_members_path(event), Views::Events::MembersList.frame_id(event) ],
      "profile edit"            => [ edit_profile_path, Views::Users::Form.frame_id ],
      "account edit"            => [ edit_account_path(account), Views::Accounts::Form.frame_id ],
      "collaborator invite"     => [ new_account_collaborator_path(account), Views::Accounts::CollaboratorForm.frame_id ],
      "profile deletion"        => [ new_profile_deletion_path, Views::Users::DeletionForm.frame_id ]
    }
  end

  it "serves every panel inside its own turbo frame, with no page chrome" do
    panels.each do |label, (path, frame_id)|
      get path, headers: { "Turbo-Frame" => frame_id }

      expect(response).to have_http_status(:success), "#{label} (#{path}) returned #{response.status}"
      expect(response.body).to include(%(<turbo-frame id="#{frame_id}">)), "#{label} (#{path}) is missing frame #{frame_id}"
      expect(response.body).not_to include("<html"), "#{label} (#{path}) rendered the full layout"
    end
  end

  it "refuses every panel on a plain html navigation" do
    panels.each do |label, (path, _frame_id)|
      get path

      expect(response).to have_http_status(:redirect), "#{label} (#{path}) rendered instead of redirecting"
    end
  end
end
