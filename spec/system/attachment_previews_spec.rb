require "rails_helper"

RSpec.describe "Attachment previews", type: :system, js: true, pdf: true do
  let(:user)     { create(:user) }
  let!(:account) { create(:account).tap { |created| created.account_users.create!(user: user) } }
  let!(:event)   { create(:event, account: account, event_date: Date.new(2026, 12, 1)) }
  let!(:supplier) do
    create(:event_supplier, :booked, event: event, name: "Solo Florals", actual_cost: 5_000)
  end

  let(:viewer_selector)   { "iframe[data-pdf-preview-target='viewer']" }
  let(:fallback_selector) { "[data-pdf-preview-target='fallback']" }

  before do
    sign_in_as(user)
    select_account(account)
  end

  def attach_contract_pdf
    supplier.contracts.attach(
      io: file_fixture("contract.pdf").open, filename: "contract.pdf", content_type: "application/pdf"
    )
  end

  def disable_inline_pdf_viewer
    page.execute_script(<<~JS)
      Object.defineProperty(navigator, 'pdfViewerEnabled', { value: false, configurable: true })
      document
        .querySelectorAll("iframe[data-pdf-preview-target='viewer']")
        .forEach((viewer) => viewer.removeAttribute('src'))
    JS
  end

  def expect_preview_never_blank
    expect(page).to have_css("#{viewer_selector}, #{fallback_selector}", visible: true, wait: 10)
  end

  describe "on the supplier show page" do
    it "renders a working PDF viewer and an open link on a plain page load" do
      attach_contract_pdf

      visit event_supplier_path(supplier)

      expect(page).to have_css("#{viewer_selector}[src]", visible: true)
      expect(page).to have_link("Open contract.pdf", visible: true)
      expect_preview_never_blank
    end

    it "keeps the preview usable after a Turbo Stream replaces the show content" do
      attach_contract_pdf
      term = create(:payment_term, :fixed, payable: supplier, amount_value: 5_000)

      visit event_supplier_path(supplier)
      expect(page).to have_css(viewer_selector, visible: true)
      disable_inline_pdf_viewer

      within("#payment-term-#{term.id}") do
        click_button "Record Payment"
      end

      within("form#remittance-add-form-term-#{term.id}") do
        find("#remittance_add_form_term_#{term.id}_amount").set("2000")
        find("[role='combobox']").click
        find("[role='option'][data-value='cash']").click
        click_button "Record Payment"
      end

      expect(page).to have_text("Paid ₱2,000.00 of ₱5,000.00")

      expect(page).to have_css(viewer_selector, visible: :all)
      expect(page).to have_link("Open contract.pdf", visible: true)
      expect_preview_never_blank
    end
  end

  describe "in the attachment dialog" do
    let!(:payment) { create(:remittance, payable: supplier, amount: 2_000) }

    before do
      payment.receipt.attach(
        io: file_fixture("contract.pdf").open, filename: "receipt.pdf", content_type: "application/pdf"
      )
    end

    def open_receipt_dialog
      page.execute_script(
        "document.querySelector(\"#remittance-row-#{payment.id} button[title='receipt.pdf']\").click()"
      )
    end

    it "renders a working PDF viewer inside the script-injected dialog" do
      visit event_supplier_path(supplier)

      open_receipt_dialog

      expect(page).to have_css("#{viewer_selector}[src]", visible: true)
      expect(page).to have_link("Open receipt.pdf", visible: true)
      expect_preview_never_blank
    end

    it "falls back to a file card when the browser has no inline PDF viewer" do
      visit event_supplier_path(supplier)
      disable_inline_pdf_viewer

      open_receipt_dialog

      expect(page).to have_css(fallback_selector, visible: true)
      expect(page).to have_css("#{viewer_selector}.hidden", visible: :all)
      expect(page).to have_link("Open receipt.pdf", visible: true)
    end
  end
end
