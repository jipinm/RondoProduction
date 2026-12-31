-- Add the published How We Work page to the existing CMS.
-- The page_key is the idempotency key; existing page records are left unchanged.
INSERT INTO `cms_pages` (
  `page_key`,
  `title`,
  `slug`,
  `content`,
  `excerpt`,
  `status`,
  `meta_title`,
  `meta_description`,
  `content_type`,
  `template`,
  `published_at`
)
SELECT
  'how-we-work',
  'How We Work',
  'how-we-work',
  '<div class="hww-page">
  <header class="hww-intro">
    <p class="hww-kicker">How we work</p>
    <h1 class="hww-title">Booking with Rondo</h1>
    <p class="hww-subtitle">Four simple steps, from choosing your event to taking your seat.</p>
  </header>

  <section class="hww-steps" aria-label="Booking steps">
    <article class="hww-step-card">
      <div class="hww-step-heading">
        <span class="hww-step-number">STEP 01</span>
        <svg class="hww-step-icon" viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="5" width="18" height="16" rx="2"></rect><path d="M3 10h18M8 3v4M16 3v4"></path></svg>
      </div>
      <h3>Choose your event</h3>
      <p>Browse upcoming events, or tell us what you have in mind. If it isn&#39;t listed, ask and we&#39;ll do our best to find it for you.</p>
    </article>
    <div class="hww-connector" aria-hidden="true"></div>
    <section class="hww-step-choice">
      <div class="hww-choice-heading">
        <span class="hww-step-number">STEP 02</span>
        <span class="hww-choice-instruction">Choose one</span>
      </div>
      <a class="hww-choice-card" href="/events">
        <div class="hww-choice-card-heading">
          <span class="hww-choice-label">TICKETS ONLY</span>
          <svg class="hww-step-icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4h10v9H7zM4 13h16v3H4zM6 16v4M18 16v4"></path></svg>
        </div>
        <h3>Select your seats</h3>
        <p>Pick your seating area from our interactive venue maps, then go straight to secure payment.</p>
        <span class="hww-choice-action">Continue to Step 3 →</span>
      </a>
      <div class="hww-or" aria-hidden="true">OR</div>
      <a class="hww-choice-card" href="/contact-us">
        <div class="hww-choice-card-heading">
          <span class="hww-choice-label">FULL TRIP</span>
          <svg class="hww-step-icon" viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="7" width="18" height="13" rx="2"></rect><path d="M8 7V5a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M3 13h18"></path></svg>
        </div>
        <h3>Build your full trip</h3>
        <p>Want the full package? We&#39;ll design an itinerary including travel and accommodation, based on your group size and preferences.</p>
        <span class="hww-choice-action">Continue to Step 3 →</span>
      </a>
    </section>
    <div class="hww-connector" aria-hidden="true"></div>
    <article class="hww-step-card">
      <div class="hww-step-heading">
        <span class="hww-step-number">STEP 03</span>
        <svg class="hww-step-icon" viewBox="0 0 24 24" aria-hidden="true"><rect x="5" y="11" width="14" height="10" rx="2"></rect><path d="M8 11V8a4 4 0 0 1 8 0v3"></path></svg>
      </div>
      <h3>Pay securely</h3>
      <p>Pay by card through our secure Stripe checkout, or by a payment link sent to your email. Your booking confirmation arrives instantly.</p>
    </article>
    <div class="hww-connector" aria-hidden="true"></div>
    <article class="hww-step-card hww-step-four">
      <div class="hww-step-heading">
        <span class="hww-step-number">STEP 04</span>
        <svg class="hww-step-icon" viewBox="0 0 24 24" aria-hidden="true"><path d="M3 7h18v3a2 2 0 0 0 0 4v3H3v-3a2 2 0 0 0 0-4z"></path><path d="M14 7v10" stroke-dasharray="2 2"></path></svg>
      </div>
      <h3>Get your tickets</h3>
      <p>Your tickets are sent to your registered email address before the event.</p>
      <p>If your booking includes pick-up tickets, we&#39;ll tell you when and where to collect them.</p>
    </article>
  </section>

  <section class="hww-actions" aria-label="Contact and browse events">
    <div class="hww-action-links">
      <a class="hww-action-link hww-browse-link" href="/events">Browse events</a>
      <a class="hww-action-link" href="/contact-us">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M21 12a9 9 0 0 1-13.5 7.8L3 21l1.2-4.5A9 9 0 1 1 21 12z"></path></svg>
        Message us on WhatsApp
      </a>
      <a class="hww-action-link" href="/contact-us">
        <svg viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="5" width="18" height="14" rx="2"></rect><path d="M3 7l9 6 9-6"></path></svg>
        Email us
      </a>
    </div>
    <p class="hww-trust">
      <span>Genuine tickets from verified sources</span>
      <span>Secure payment</span>
      <span>Real people on WhatsApp and email</span>
    </p>
  </section>

  <footer class="hww-good-to-know">
    <p class="hww-good-to-know-label">Good to know</p>
    <div class="hww-good-to-know-grid">
      <div>
        <h3>Genuine tickets, from verified sources</h3>
        <p>Every ticket we sell comes directly from clubs, venues or authorised suppliers. We don&#39;t sell tickets we can&#39;t confirm, and we tell you exactly what you&#39;re buying.</p>
      </div>
      <div>
        <h3>When and how you receive your tickets</h3>
        <p>How tickets are delivered depends on the event organiser, but they&#39;re usually sent electronically to your email. We confirm the method and expected timing on your booking confirmation, so there are no surprises.</p>
        <p>Many organisers release tickets close to the event, so it&#39;s normal for delivery to happen in the final days. Your booking is confirmed and secured from the moment you pay, and we&#39;ll keep you informed until your tickets arrive.</p>
      </div>
      <div>
        <h3>Travel, arranged around the event</h3>
        <p>A match or race is only part of the trip. Our packages bring the essentials together, so you can focus on being there. A package can include:</p>
        <ul>
          <li>Match or event tickets, including hospitality options</li>
          <li>Return flights</li>
          <li>Hotel stays close to the venue or city centre</li>
          <li>Airport and venue transfers</li>
          <li>Extras such as golf bookings and cultural visits</li>
        </ul>
        <p>Travelling as a couple, a family, a group of friends or a corporate party? Tell us your dates, budget and preferences and we&#39;ll shape a package that fits. Group and corporate bookings are welcome.</p>
      </div>
      <div>
        <h3>Secure payment, clear terms</h3>
        <p>Payments are processed securely through Stripe, with encrypted checkout. You can pay online at checkout, or through a secure payment link sent to your email. Your booking confirmation arrives instantly.</p>
        <p><b>If an event is cancelled:</b> if the organiser cancels an event, we&#39;ll refund your tickets once the organiser has refunded Rondo.</p>
        <p><b>If an event is postponed:</b> your tickets remain valid for the new date. We&#39;ll share any updates about the postponement with the person who made the booking.</p>
      </div>
      <div>
        <h3>Here when you need us</h3>
        <p>You&#39;ll speak to a real person who knows your booking, before you travel and on event day.</p>
        <ul>
          <li>Email</li>
          <li>WhatsApp</li>
        </ul>
      </div>
    </div>
  </footer>
</div>',
  'Learn how booking with Rondo works, from choosing an event to receiving your tickets.',
  'published',
  'How We Work | Rondo Sports Tickets',
  'Learn how booking with Rondo works, from choosing an event to receiving your tickets.',
  'html',
  'default',
  CURRENT_TIMESTAMP
WHERE NOT EXISTS (
  SELECT 1
  FROM `cms_pages`
  WHERE `page_key` = 'how-we-work'
);
