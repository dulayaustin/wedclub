# frozen_string_literal: true

FeaturePage = Data.define(:slug, :name, :icon, :summary, :title, :meta_description, :heading, :intro, :sections, :faqs)

class FeaturePage
  Section = Data.define(:heading, :body)
  Faq = Data.define(:question, :answer)

  PAGES = [
    new(
      slug: "wedding-budget-planner",
      name: "Budget planner",
      icon: "calculator",
      summary: "Set a total budget, allocate it across venues and suppliers, and compare it with actual costs.",
      title: "Wedding Budget Planner | #{Wedclub::APP_NAME}",
      meta_description: "Plan your wedding budget for free. Set a total budget, allocate it across venues and suppliers, and compare it with actual costs.",
      heading: "Wedding Budget Planner",
      intro: "Set one total budget for the wedding, split it across your church, reception and every supplier, and watch the numbers update as you book and pay. #{Wedclub::APP_NAME} replaces the budget spreadsheet with a planner that always adds up.",
      sections: [
        Section.new(
          heading: "Allocate your budget",
          body: "Start with the amount you have agreed on with your fiancé or your families, then give each line a target: ceremony venue, reception venue, caterer, photo and video, hair and makeup, flowers, gown and barong. #{Wedclub::APP_NAME} shows how much of the total is already allocated and how much is left to assign."
        ),
        Section.new(
          heading: "Compare the plan with real contracts",
          body: "When you book a venue or supplier, its contract amount flows into the budget. You see straight away whether the caterer quote fits the allocation or whether you need to move money from another line, before you sign, not after."
        ),
        Section.new(
          heading: "See how much is left to spend",
          body: "#{Wedclub::APP_NAME} subtracts your actual costs from the total budget, so you always know how much room is left. To keep on top of deposits and installments, pair it with the payment tracker."
        ),
        Section.new(
          heading: "Share it with your partner and planner",
          body: "Invite your partner, a family member or your coordinator as a collaborator. Everyone works from the same numbers, so nobody plans from an outdated copy."
        )
      ],
      faqs: [
        Faq.new(
          question: "How much does a wedding cost in the Philippines?",
          answer: "It depends on guest count, location and suppliers. Many couples spend from a few hundred thousand pesos for an intimate celebration to well over a million for a large reception. The budget planner helps you decide where your own money goes."
        ),
        Faq.new(
          question: "Is the wedding budget planner free?",
          answer: "Yes. Creating an account and planning your budget on #{Wedclub::APP_NAME} costs nothing."
        )
      ]
    ),
    new(
      slug: "wedding-guest-list-manager",
      name: "Guest list manager",
      icon: "users",
      summary: "Group guests, track RSVPs, and count adults and kids for both sides of the family.",
      title: "Wedding Guest List Manager & RSVP Tracker | #{Wedclub::APP_NAME}",
      meta_description: "Build your wedding guest list for free. Group guests, track RSVPs, and count adults and kids for the bride's and groom's sides in one place.",
      heading: "Wedding Guest List Manager & RSVP Tracker",
      intro: "Filipino weddings have big guest lists: relatives from both sides, ninongs and ninangs, officemates, barkada. #{Wedclub::APP_NAME} keeps every name in one list that you can sort, group and count in seconds.",
      sections: [
        Section.new(
          heading: "Organize guests your way",
          body: "Create your own categories, such as family, principal sponsors, entourage, friends and work, and mark each guest as a guest of the bride, the groom or both. Finding out how many seats each side needs takes one look."
        ),
        Section.new(
          heading: "Track RSVPs as they come in",
          body: "Mark each guest as attending, declined or no reply yet, and the counts update immediately. Chase the people who have not answered before your caterer needs the final headcount."
        ),
        Section.new(
          heading: "Count adults and kids separately",
          body: "Caterers and venues often price adults and children differently. Tag each guest's age group so your final count matches how your suppliers bill you."
        )
      ],
      faqs: [
        Faq.new(
          question: "Is there a limit on the number of guests?",
          answer: "No. Add as many guests as your wedding needs, free of charge."
        ),
        Faq.new(
          question: "Can my partner edit the guest list too?",
          answer: "Yes. Invite them as a collaborator and you both work on the same list."
        )
      ]
    ),
    new(
      slug: "wedding-checklist",
      name: "Wedding checklist",
      icon: "clipboard-document-check",
      summary: "Build your own checklist, tick off tasks, and watch your progress up to the big day.",
      title: "Wedding Checklist | #{Wedclub::APP_NAME}",
      meta_description: "A free, editable wedding checklist for the Philippines. Group tasks, tick them off, and track your progress from engagement to wedding day.",
      heading: "Wedding Checklist",
      intro: "From booking the church, securing the marriage license and confirming the last supplier, there is a lot to remember. Build your checklist in #{Wedclub::APP_NAME} and see at a glance how far along you are.",
      sections: [
        Section.new(
          heading: "Make the checklist yours",
          body: "Create as many checklists as you need, split each one into groups, such as documents, church requirements, suppliers and the week before, and add your own tasks. Drag tasks to reorder them as plans change."
        ),
        Section.new(
          heading: "Tick off tasks and watch progress grow",
          body: "Every checklist shows a progress bar, so you always know what is done and what still needs attention."
        ),
        Section.new(
          heading: "Keep it next to the rest of your plan",
          body: "Your checklist lives beside your budget, guest list, venues and suppliers, so you are not juggling a notes app, a spreadsheet and a group chat."
        )
      ],
      faqs: [
        Faq.new(
          question: "What documents do I need for a church wedding in the Philippines?",
          answer: "Parishes usually ask for baptismal and confirmation certificates, a marriage license, CENOMAR, and proof of the pre-Cana seminar, but requirements vary. Check with your parish and add each item to your checklist."
        ),
        Faq.new(
          question: "Is the wedding checklist free?",
          answer: "Yes. #{Wedclub::APP_NAME} is free to use, checklists included."
        )
      ]
    ),
    new(
      slug: "wedding-supplier-tracker",
      name: "Venues & suppliers",
      icon: "map-pin",
      summary: "Compare prospects, book the church and reception, and keep contracts and contacts together.",
      title: "Wedding Venue & Supplier Organizer | #{Wedclub::APP_NAME}",
      meta_description: "Organize wedding venues and suppliers for free. Compare prospects, store contracts and packages, and keep every contact person in one place.",
      heading: "Wedding Venue & Supplier Organizer",
      intro: "Caterer, photographer, coordinator, florist, lights and sounds: a typical wedding has a dozen suppliers or more. #{Wedclub::APP_NAME} keeps every one of them, from first inquiry to booking, in one organized list.",
      sections: [
        Section.new(
          heading: "Compare prospects before you book",
          body: "Add every supplier you are considering as a prospect, grouped by category. When you decide, mark one as booked and the others stay on record in case plans change."
        ),
        Section.new(
          heading: "Ceremony and reception venues",
          body: "Track the church and the reception venue separately, with their dates, times and addresses, so the whole day's schedule is clear to everyone."
        ),
        Section.new(
          heading: "Contracts, packages and contacts together",
          body: "Upload contracts and package inclusions, and save each supplier's contact people. When you need to call the caterer on the morning of the wedding, the number is right there."
        )
      ],
      faqs: [
        Faq.new(
          question: "Can I store supplier contracts?",
          answer: "Yes. Attach contract files and package details to each venue and supplier."
        ),
        Faq.new(
          question: "Is it only for couples, or also for wedding coordinators?",
          answer: "Both. Couples use #{Wedclub::APP_NAME} for their own wedding, and coordinators use it to keep each client's suppliers organized."
        )
      ]
    ),
    new(
      slug: "wedding-payment-tracker",
      name: "Payment tracker",
      icon: "banknotes",
      summary: "Set reservation fees and installments, log payments, and get reminded before they are due.",
      title: "Wedding Payment Schedule Tracker | #{Wedclub::APP_NAME}",
      meta_description: "Track wedding supplier payments for free. Set reservation fees, installments and final balances, log payments, and get reminders before they are due.",
      heading: "Wedding Payment Schedule Tracker",
      intro: "Reservation fee, downpayment, second installment, full payment a month before the wedding: every supplier has its own schedule. #{Wedclub::APP_NAME} tracks them all so no payment slips through the cracks.",
      sections: [
        Section.new(
          heading: "Payment terms that match your contracts",
          body: "Set each term as a fixed amount or a percentage of the contract, due on a date or relative to the booking or the wedding day. #{Wedclub::APP_NAME} works out the due dates for you."
        ),
        Section.new(
          heading: "Log every payment",
          body: "Record each payment you make against its term and see the remaining balance per supplier and for the whole wedding."
        ),
        Section.new(
          heading: "Reminders before payments are due",
          body: "#{Wedclub::APP_NAME} sends reminders ahead of upcoming due dates, so you are never caught off guard by a supplier asking for the balance."
        ),
        Section.new(
          heading: "See the whole wedding at a glance",
          body: "The financial report rolls every venue and supplier into one view: the total cost, how much you have paid, how much is still unpaid, and how far along you are. Filter it to your booked suppliers, or include the prospects you are still weighing."
        )
      ],
      faqs: [
        Faq.new(
          question: "Can I track deposits and installments?",
          answer: "Yes. Each venue and supplier can have its own schedule of payment terms, and you log each payment against them."
        ),
        Faq.new(
          question: "Can a payment be a percentage of the contract?",
          answer: "Yes. Payment terms can be a fixed amount or a percentage of the contract price."
        ),
        Faq.new(
          question: "Does #{Wedclub::APP_NAME} process payments?",
          answer: "No. #{Wedclub::APP_NAME} tracks what you owe and what you have paid; you pay suppliers directly the way you agreed with them."
        )
      ]
    )
  ].freeze

  def self.all = PAGES

  def self.slugs = PAGES.map(&:slug)

  def self.find_by_slug(slug)
    PAGES.find { |page| page.slug == slug }
  end

  def path = "/#{slug}"
end
