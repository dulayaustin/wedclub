# frozen_string_literal: true

class Views::LegalPages::Terms < Views::LegalPages::Base
  TITLE = "Terms of Service | #{Wedclub::APP_NAME}"
  DESCRIPTION = "The terms that apply when you use #{Wedclub::APP_NAME}, the free wedding planner for couples and coordinators in the Philippines."

  private

  def heading
    "Terms of Service"
  end

  def render_document
    render_agreement
    render_eligibility
    render_accounts
    render_collaborators
    render_your_content
    render_other_peoples_data
    render_acceptable_use
    render_suppliers_and_payments
    render_service_changes
    render_intellectual_property
    render_termination
    render_disclaimers
    render_limitation_of_liability
    render_indemnity
    render_governing_law
    render_changes
    render_contact
  end

  def render_agreement
    legal_section("Agreement to these terms") do
      paragraph do
        plain "These Terms of Service (\"Terms\") govern your use of #{Wedclub::APP_NAME}, the wedding planning service at wedclub.ph (the \"Service\"). "
        plain "By creating an account or using the Service, you agree to these Terms and to our "
        page_link("Privacy Policy", privacy_path)
        plain ". If you do not agree, do not use the Service."
      end
    end
  end

  def render_eligibility
    legal_section("Who can use #{Wedclub::APP_NAME}") do
      paragraph do
        plain "You must be at least eighteen (18) years old and able to enter into a binding contract under Philippine law to create an account. "
        plain "If you use #{Wedclub::APP_NAME} on behalf of a business, such as a coordination company, you confirm that you are authorised to accept these Terms on its behalf."
      end
    end
  end

  def render_accounts
    legal_section("Your account") do
      bullet_list([
        "Give accurate information when you sign up and keep it up to date.",
        "Keep your password confidential and do not share your account. You are responsible for activity under your account.",
        "Tell us right away at #{SUPPORT_EMAIL} if you suspect unauthorised access to your account.",
        "The person who creates an event account is its owner. The owner can invite collaborators and transfer ownership to another member."
      ])
    end
  end

  def render_collaborators
    legal_section("Collaborators") do
      paragraph do
        plain "You can invite your partner, family members or a coordinator to work on an event with you. "
        plain "Collaborators can view and change that event's planning records, including budgets, guest lists, contracts and payments. "
        plain "Invite only people you trust. If a collaborator should no longer have access, contact us and we will help remove them. "
        plain "Changes a collaborator makes are their responsibility and the responsibility of the owner who invited them."
      end
    end
  end

  def render_your_content
    legal_section("Your content") do
      paragraph do
        plain "You keep ownership of everything you add to #{Wedclub::APP_NAME}, including event details, guest lists, notes, contracts and other files (\"Your Content\"). "
        plain "You give us a limited, non-exclusive, royalty-free licence to store, copy, process and display Your Content only as needed to provide the Service to you and your collaborators. "
        plain "This licence ends when Your Content is deleted from the Service, except for copies kept in backups for the period described in the Privacy Policy."
      end
      paragraph do
        plain "You are responsible for Your Content and confirm that you have the right to upload it. Keep your own copies of important documents such as signed contracts and official receipts."
      end
    end
  end

  def render_other_peoples_data
    legal_section("Personal data of other people") do
      paragraph do
        plain "When you add information about your guests, suppliers, venue contacts or collaborators, you confirm that you obtained it lawfully and are entitled to use it for planning your event, "
        plain "and that you will process it in accordance with the Data Privacy Act of 2012. "
        plain "Do not add sensitive personal information about others unless it is necessary and you have a lawful basis to do so. "
        plain "We process this information on your behalf as described in the Privacy Policy."
      end
    end
  end

  def render_acceptable_use
    legal_section("Acceptable use") do
      paragraph { "You agree not to:" }
      bullet_list([
        "Use the Service for anything unlawful, fraudulent or harmful, or to violate the rights of others, including their privacy.",
        "Upload malware or content that is defamatory, obscene, or that infringes intellectual property.",
        "Try to access accounts, events or data that are not yours, or probe, scan or test the vulnerability of the Service without our written permission.",
        "Disrupt or overload the Service, or access it through automated means other than an ordinary web browser.",
        "Copy, resell or build a competing service from the Service or its content.",
        "Use the Service to send spam or unsolicited messages."
      ])
    end
  end

  def render_suppliers_and_payments
    legal_section("Suppliers, venues and payments") do
      paragraph do
        plain "#{Wedclub::APP_NAME} is a planning tool. We are not a party to any agreement between you and a venue, supplier or coordinator, and we do not endorse or guarantee them. "
        plain "Any dispute about bookings, services, deposits or refunds is between you and the venue or supplier."
      end
      paragraph do
        plain "#{Wedclub::APP_NAME} does not process payments. Budgets, payment schedules, reminders and reports are based on the information you enter and are for your convenience only. "
        plain "Always confirm amounts and due dates against your signed contracts and official receipts."
      end
    end
  end

  def render_service_changes
    legal_section("Price and changes to the Service") do
      paragraph do
        plain "#{Wedclub::APP_NAME} is currently free to use. We may add, change or remove features, and we may introduce paid plans in the future. "
        plain "We will tell you before any charge applies to you, and we will never charge you without your agreement."
      end
    end
  end

  def render_intellectual_property
    legal_section("Our intellectual property") do
      paragraph do
        plain "The Service, including its software, design, text and the #{Wedclub::APP_NAME} name and logo, belongs to #{Wedclub::APP_NAME} and its licensors and is protected by the Intellectual Property Code of the Philippines and other laws. "
        plain "These Terms do not give you any right to use our name or branding. If you send us feedback or suggestions, we may use them without any obligation to you."
      end
    end
  end

  def render_termination
    legal_section("Ending your use of #{Wedclub::APP_NAME}") do
      paragraph do
        plain "You may stop using the Service at any time and delete your account yourself from Settings › Profile, or by emailing "
        email_link(PRIVACY_EMAIL)
        plain ". Deleting your account permanently removes the accounts you own together with their events. "
        plain "If other people are members of an account you own, you must first make one of them the owner, so their planning records are not lost."
      end
      paragraph do
        plain "We may suspend or close an account that breaches these Terms, puts other users or the Service at risk, or where required by law. "
        plain "Where reasonable, we will give you notice and a chance to export Your Content first."
      end
    end
  end

  def render_disclaimers
    legal_section("Disclaimers") do
      paragraph do
        plain "We work hard to keep #{Wedclub::APP_NAME} available and accurate, but the Service is provided \"as is\" and \"as available\". "
        plain "To the extent permitted by law, we do not warrant that it will be uninterrupted, error-free or fit for a particular purpose, or that reminders will always be delivered. "
        plain "Nothing in these Terms excludes rights you have under Philippine consumer protection law that cannot be waived."
      end
    end
  end

  def render_limitation_of_liability
    legal_section("Limitation of liability") do
      paragraph do
        plain "To the extent permitted by law, #{Wedclub::APP_NAME} is not liable for indirect, incidental, special or consequential damages, or for loss of profits, data or goodwill, arising from your use of the Service, "
        plain "including missed payments, bookings or deadlines and disputes with suppliers or venues. "
        plain "Because the Service is provided free of charge, our total liability for any claim relating to the Service is limited to the amount you paid us in the twelve (12) months before the claim, if any. "
        plain "This does not limit liability for fraud, gross negligence or wilful misconduct, or any liability that cannot be limited under Philippine law, including under the Data Privacy Act of 2012."
      end
    end
  end

  def render_indemnity
    legal_section("Indemnity") do
      paragraph do
        plain "You agree to indemnify #{Wedclub::APP_NAME} against claims, losses and expenses, including reasonable legal fees, arising from Your Content, your breach of these Terms, "
        plain "or your violation of any law or the rights of another person, including their data privacy rights."
      end
    end
  end

  def render_governing_law
    legal_section("Governing law and disputes") do
      paragraph do
        plain "These Terms are governed by the laws of the Republic of the Philippines. "
        plain "Before going to court, please contact us so we can try to resolve the matter informally. "
        plain "Any dispute that cannot be settled amicably will be brought before the proper courts of the Philippines."
      end
    end
  end

  def render_changes
    legal_section("Changes to these terms") do
      paragraph do
        plain "We may update these Terms from time to time. The effective date at the top shows when they were last revised. "
        plain "If a change is material, we will notify you by email or in the app before it takes effect. Continuing to use the Service after that means you accept the updated Terms."
      end
    end
  end

  def render_contact
    legal_section("Contact us") do
      paragraph do
        plain "Questions about these Terms? Email "
        email_link(SUPPORT_EMAIL)
        plain "."
      end
    end
  end
end
