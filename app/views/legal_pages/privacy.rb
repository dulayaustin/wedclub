# frozen_string_literal: true

class Views::LegalPages::Privacy < Views::LegalPages::Base
  TITLE = "Privacy Policy | #{Wedclub::APP_NAME}"
  DESCRIPTION = "How #{Wedclub::APP_NAME} collects, uses, shares and protects your personal data in line with the Philippine Data Privacy Act of 2012 (Republic Act No. 10173)."
  EFFECTIVE_ON = Date.new(2026, 11, 27)

  private

  def heading
    "Privacy Policy"
  end

  def effective_on
    EFFECTIVE_ON
  end

  def render_document
    render_introduction
    render_data_we_collect
    render_data_about_other_people
    render_purposes
    render_marketing_emails
    render_lawful_basis
    render_sharing
    render_cross_border_transfers
    render_retention
    render_security
    render_cookies
    render_rights
    render_exercising_rights
    render_children
    render_changes
    render_contact
  end

  def render_introduction
    legal_section("About this policy") do
      paragraph do
        plain "#{Wedclub::APP_NAME} (\"#{Wedclub::APP_NAME}\", \"we\", \"us\") is a wedding planning service at wedclub.ph. "
        plain "We respect your privacy and are committed to protecting your personal data in accordance with the "
        strong(class: "text-foreground") { "Data Privacy Act of 2012 (Republic Act No. 10173)" }
        plain ", its Implementing Rules and Regulations, and the issuances of the National Privacy Commission (NPC)."
      end
      paragraph do
        plain "This policy explains what personal data we collect, why we collect it, who we share it with, how long we keep it, and the rights you have over it. "
        plain "It should be read together with our "
        page_link("Terms of Service", terms_path)
        plain "."
      end
      paragraph do
        plain "For the account information you give us, #{Wedclub::APP_NAME} acts as the personal information controller. "
        plain "For information you enter about other people, such as guests, suppliers and collaborators, #{Wedclub::APP_NAME} processes it on your behalf and according to your instructions."
      end
    end
  end

  def render_data_we_collect
    legal_section("Personal data we collect") do
      legal_subsection("Information you give us") do
        bullet_list([
          "Account details: first and last name, email address, password (stored only as a one-way hash), and optionally a phone number, address and profile photo.",
          "Your role in the event, such as bride, groom or coordinator.",
          "Event details: event name, wedding date, venues, schedules, theme and notes.",
          "Planning records: budgets, checklists, supplier and venue bookings, packages, contracts and other files you upload, payment terms, and payments you record (amounts, dates, payment method, reference numbers and who paid).",
          "Messages you send us when you contact support or exercise your privacy rights."
        ])
      end
      legal_subsection("Information collected automatically") do
        bullet_list([
          "Technical data: IP address, browser type, device information, and the pages you request, recorded in server logs to keep the service secure and working.",
          "Cookies that keep you signed in and protect your forms. See \"Cookies\" below.",
          "Notifications we generate for your account, such as upcoming and overdue payment reminders, and whether you have read them."
        ])
      end
      paragraph do
        plain "We do not ask for sensitive personal information such as your government-issued identification numbers, health records, religious or political affiliations. "
        plain "Please do not upload documents containing such information unless it is necessary for your planning."
      end
      paragraph do
        plain "#{Wedclub::APP_NAME} does not process payments. Payment records you enter are notes for your own tracking; we never collect credit card or bank account credentials."
      end
    end
  end

  def render_data_about_other_people
    legal_section("Information about other people") do
      paragraph do
        plain "Planning a wedding involves other people. You may add guest names, their age group (adult or child), which side they are invited by and their RSVP status; "
        plain "supplier and venue contact persons with their phone numbers, email addresses and social media handles; and the email addresses of collaborators you invite."
      end
      paragraph do
        plain "When you add this information you confirm that you are entitled to share it with us for planning your event, and that you will inform these people where appropriate. "
        plain "We use it only to provide the service to you and your collaborators. We never contact your guests or market to them. "
        plain "We email a collaborator only to deliver the invitation you asked us to send."
      end
      paragraph do
        plain "Anyone whose information was added to #{Wedclub::APP_NAME} may contact us at "
        email_link(PRIVACY_EMAIL)
        plain " to exercise their rights, and we will coordinate with the account owner."
      end
    end
  end

  def render_purposes
    legal_section("How we use your personal data") do
      bullet_list([
        "To create and manage your account, verify your email address and sign you in.",
        "To provide the planning features: budget, guest list, checklists, venues, suppliers, payments and reports.",
        "To let you share an event with the collaborators you invite.",
        "To send service emails such as account confirmation, password resets, collaborator invitations and payment due reminders.",
        "To send you marketing emails about #{Wedclub::APP_NAME}, such as a monthly countdown to your event, promotions and product news, unless you turn them off.",
        "To keep the service secure, prevent abuse and fraud, and troubleshoot problems.",
        "To understand how features are used in aggregate so we can improve them.",
        "To comply with legal obligations and respond to lawful requests from authorities."
      ])
      paragraph do
        plain "We do not sell your personal data, we do not share it with advertisers or use it to show you third-party ads, and we do not make decisions about you based solely on automated processing or profiling."
      end
    end
  end

  def render_marketing_emails
    legal_section("Marketing emails") do
      paragraph do
        plain "We may email you about #{Wedclub::APP_NAME} itself. These emails are sent only to the email address on your account, and never to your guests, suppliers or other people you add to an event. They fall into these categories:"
      end
      term_list(EmailSubscription::CATEGORY_DESCRIPTIONS.map { |category, description| [ EmailSubscription::CATEGORY_NAMES.fetch(category), description ] })
      paragraph do
        plain "To write these emails we use your first name and the names and dates of the events you help plan. "
        plain "You can turn each category on or off at any time from Settings › Email Preferences, or with the unsubscribe link at the bottom of every marketing email. "
        plain "Turning them off does not affect service emails such as password resets and payment due reminders, which are needed to run your account."
      end
    end
  end

  def render_lawful_basis
    legal_section("Lawful basis for processing") do
      paragraph { "Under Section 12 of the Data Privacy Act, we process your personal data on these grounds:" }
      term_list([
        [ "Contract", "Processing that is necessary to provide the service you signed up for under our Terms of Service." ],
        [ "Consent", "Your consent, given when you create your account. You may withdraw it at any time, but we may then be unable to continue providing the service. Marketing emails also rely on your consent, which you can withdraw for them alone, category by category, without affecting the service." ],
        [ "Legal obligation", "Processing that is required to comply with Philippine law or a lawful order." ],
        [ "Legitimate interests", "Keeping the service secure, preventing misuse and improving the product, where these interests are not overridden by your fundamental rights and freedoms." ]
      ])
    end
  end

  def render_sharing
    legal_section("Who we share your data with") do
      paragraph { "We share personal data only as needed to run the service:" }
      term_list([
        [ "Your collaborators", "People you invite to an event can see and edit that event's planning records. Only the people you choose are invited." ],
        [ "Service providers", "Companies that host and operate parts of #{Wedclub::APP_NAME} for us under contracts that require them to protect your data and use it only on our instructions. These currently include DigitalOcean (database hosting), Amazon Web Services (file storage) and Resend (email delivery), together with our cloud server provider." ],
        [ "Authorities", "Government agencies, courts or law enforcement when required by law, or when necessary to protect the rights, property or safety of #{Wedclub::APP_NAME}, our users or the public." ],
        [ "Successors", "A successor entity in the event of a merger, acquisition or sale of assets, which will remain bound by this policy." ]
      ])
    end
  end

  def render_cross_border_transfers
    legal_section("Data stored outside the Philippines") do
      paragraph do
        plain "Our service providers store and process data in data centres outside the Philippines, including in Singapore and the United States. "
        plain "As required by Section 21 of the Data Privacy Act, we remain responsible for personal data transferred to them and use contractual and other reasonable means to ensure it receives a comparable level of protection."
      end
    end
  end

  def render_retention
    legal_section("How long we keep your data") do
      bullet_list([
        "Account and event data is kept for as long as your account is active, so you can return to your planning records after the wedding.",
        "When you delete your account from Settings › Profile, your personal data is deleted immediately. If you ask us by email instead, we do it within thirty (30) days. Copies in encrypted backups are overwritten in the normal backup cycle, within ninety (90) days.",
        "Server logs are kept for a short period, normally no longer than thirty (30) days, unless needed to investigate a security incident.",
        "We may keep limited records for longer where the law requires it or to establish, exercise or defend legal claims."
      ])
      paragraph do
        plain "Deleting your account also deletes the accounts you own and their events. If other people are members of an account you own, you must first make one of them the owner, so their planning records are not lost. "
        plain "Planning records you added to someone else's account stay with that account."
      end
    end
  end

  def render_security
    legal_section("How we protect your data") do
      paragraph { "We implement reasonable and appropriate organisational, physical and technical security measures, including:" }
      bullet_list([
        "Encryption of data in transit with HTTPS, and encrypted connections to our database.",
        "Passwords stored only as salted one-way hashes; we can never see your password.",
        "Access to production systems limited to authorised personnel who need it for their work and are bound by confidentiality.",
        "Data separated per account, so only members of an account can see its events.",
        "Regular updates and security checks of the software we depend on."
      ])
      paragraph do
        plain "No system is completely secure. If a personal data breach occurs that is likely to give rise to a real risk of serious harm, "
        plain "we will notify the National Privacy Commission and affected data subjects within seventy-two (72) hours of becoming aware of it, as required by NPC regulations."
      end
    end
  end

  def render_cookies
    legal_section("Cookies") do
      paragraph { "#{Wedclub::APP_NAME} uses only cookies that are strictly necessary for the service to work:" }
      bullet_list([
        "A session cookie that keeps you signed in while you use #{Wedclub::APP_NAME}.",
        "A \"remember me\" cookie, only if you choose that option when signing in.",
        "Security tokens that protect your forms from cross-site request forgery."
      ])
      paragraph do
        plain "We do not use advertising or third-party tracking cookies. You can block cookies in your browser, but you will not be able to sign in."
      end
    end
  end

  def render_rights
    legal_section("Your rights as a data subject") do
      paragraph { "Under the Data Privacy Act you have the right:" }
      term_list([
        [ "To be informed", "whether, how and why your personal data is being processed, as explained in this policy." ],
        [ "To access", "a copy of the personal data we hold about you and information about how it is processed." ],
        [ "To object", "to processing, including processing based on consent or legitimate interests, and to withdraw your consent." ],
        [ "To erasure or blocking", "to have your personal data suspended, withdrawn, removed or destroyed when it is incomplete, outdated, false, unlawfully obtained, no longer necessary, or when you withdraw consent." ],
        [ "To rectification", "to have inaccurate or incomplete personal data corrected. You can update most of your details yourself from your profile." ],
        [ "To data portability", "to obtain your personal data in an electronic and commonly used format." ],
        [ "To damages", "to be indemnified for damages sustained because of inaccurate, incomplete, outdated, false, unlawfully obtained or unauthorised use of your personal data." ],
        [ "To file a complaint", "with the National Privacy Commission if you believe your rights have been violated." ]
      ])
      paragraph do
        plain "Your lawful heirs and assigns may exercise these rights on your behalf if you are deceased or incapacitated."
      end
    end
  end

  def render_exercising_rights
    legal_section("How to exercise your rights") do
      paragraph do
        plain "Email our Data Protection Officer at "
        email_link(PRIVACY_EMAIL)
        plain " from the email address on your account and tell us which right you want to exercise. "
        plain "We may ask you to confirm your identity before acting on the request. "
        plain "We will respond within fifteen (15) working days and act on valid requests free of charge."
      end
      paragraph do
        plain "You can correct your details from Settings › Profile and delete your account yourself from the same page at any time. "
        plain "You can stop marketing emails from Settings › Email Preferences."
      end
      paragraph do
        plain "If you are not satisfied with our response, you may lodge a complaint with the National Privacy Commission at "
        page_link("privacy.gov.ph", "https://privacy.gov.ph")
        plain "."
      end
    end
  end

  def render_children
    legal_section("Children") do
      paragraph do
        plain "#{Wedclub::APP_NAME} accounts are for people who are at least eighteen (18) years old. We do not knowingly collect personal data directly from minors. "
        plain "Couples may list children among their guests; this is limited to their name, age group and RSVP and is processed only for planning the event. "
        plain "If you believe a minor has created an account, contact us and we will delete it."
      end
    end
  end

  def render_changes
    legal_section("Changes to this policy") do
      paragraph do
        plain "We may update this policy as the service or the law changes. The effective date at the top shows when it was last revised. "
        plain "If we make material changes, we will notify you by email or in the app before they take effect."
      end
    end
  end

  def render_contact
    legal_section("Contact us") do
      paragraph do
        plain "For questions about this policy or your personal data, contact our Data Protection Officer at "
        email_link(PRIVACY_EMAIL)
        plain ". For anything else, email "
        email_link(SUPPORT_EMAIL)
        plain "."
      end
    end
  end
end
