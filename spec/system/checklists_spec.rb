require "rails_helper"

RSpec.describe "Checklists", type: :system do
  let(:user) { create(:user) }
  let!(:account) { create(:account).tap { |a| a.account_users.create!(user: user) } }
  let!(:event) { create(:event, account: account) }
  # Event auto-creates Checklist::DEFAULT_CHECKLISTS via after_create callback
  let(:checklist) { event.checklists.find_by!(name: "Things to bring on the wedding day") }

  before do
    sign_in_as(user)
    select_account(account) # redirects to event show, setting event session
  end

  describe "the checklist detail page" do
    let!(:item) { create(:checklist_item, checklist: checklist, content: "Wedding rings") }

    before { visit checklist_path(checklist) }

    it "renders the item" do
      expect(page).to have_css("p", text: "Wedding rings")
    end

    it "gives every item a drag handle" do
      expect(page).to have_css("#checklist-item-#{item.id} [data-sortable-handle]")
    end

    it "renders an empty group as a drop target" do
      group = create(:checklist_group, checklist: checklist, name: "Documents")
      visit checklist_path(checklist)

      within("#checklist-group-#{group.id}") do
        expect(page).to have_css("[data-controller='sortable']")
        expect(page).to have_text("No items here yet")
      end
    end
  end

  describe "item notes" do
    it "renders no notes trigger when the item has no notes" do
      item = create(:checklist_item, checklist: checklist, content: "Wedding rings")
      visit checklist_path(checklist)

      expect(page).to have_no_css("#checklist-item-#{item.id} [aria-label='Notes']")
    end

    context "when the item has notes", js: true do
      let!(:item) do
        create(:checklist_item, checklist: checklist, content: "Wedding rings",
                                notes: "Ask the best man to hold them.")
      end

      before { visit checklist_path(checklist) }

      # The accordion collapses by animating grid-template-rows to 0fr, which
      # leaves the text in the DOM, so height is what distinguishes the states.
      def notes_panel_height
        page.evaluate_script(
          "document.querySelector(\"#checklist-item-#{item.id} [data-ruby-ui--accordion-target='content']\").offsetHeight"
        )
      end

      it "renders the notes text" do
        expect(page).to have_css("#checklist-item-#{item.id}", text: "Ask the best man to hold them.")
      end

      it "keeps the notes collapsed until the trigger is clicked" do
        expect(notes_panel_height).to eq(0)

        find("#checklist-item-#{item.id} [aria-label='Notes']").click
        wait_until { notes_panel_height.positive? }

        find("#checklist-item-#{item.id} [aria-label='Notes']").click
        wait_until { notes_panel_height.zero? }
      end
    end
  end

  describe "reordering by drag and drop", js: true do
    let!(:group) { create(:checklist_group, checklist: checklist, name: "Documents") }
    let!(:first)  { create(:checklist_item, checklist: checklist, content: "First") }
    let!(:second) { create(:checklist_item, checklist: checklist, content: "Second") }

    before { visit checklist_path(checklist) }

    it "reorders items within a list" do
      expect(page).to have_css("p", text: "Second")

      find("#checklist-item-#{first.id} [data-sortable-handle]")
        .drag_to(find("#checklist-item-#{second.id}"), steps: 20)

      # The drag reorders the DOM optimistically, so wait on the persisted order.
      wait_until { checklist.checklist_items.order(:position).pluck(:content) == %w[Second First] }
    end

    it "moves an item into another group" do
      find("#checklist-item-#{first.id} [data-sortable-handle]")
        .drag_to(find("#checklist-group-#{group.id} [data-controller='sortable']"), steps: 20)

      wait_until { first.reload.checklist_group_id == group.id }
      expect(page).to have_css("#checklist-group-#{group.id}", text: "First")
    end
  end
end
