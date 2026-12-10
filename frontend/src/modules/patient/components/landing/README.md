# Patient homepage integration

`PortalLandingPage.tsx` serves `/`. `template.html` is an exact copy of the supplied
Tâm An HTML (SHA-256 `94992a838b535b76407fbc9a3febaba765171e656d2130dc6a4d26b6e67cb8a9`).
Keep this source unchanged so animation changes can be reviewed against the design.

`document.ts` injects live public catalog data and existing application routes.
The document runs in a same-origin `srcDoc` iframe to preserve the original
viewport, CSS and animation lifecycle. The banner and static sections render
before public data arrives. Specialties and doctors update independently inside
the same iframe, so data refreshes keep video playback and scroll position.
The shared header and chatbot stay in the parent. The shared footer mounts
into the iframe as soon as its markup is ready.

The adapter changes data, counts and destinations, not animation timings or
easing. `landing.css` adds integration styles. GSAP and its plugins load from
local build assets after the first paint. The Google Fonts stylesheet loads
without blocking the page. If the animation runtime fails, static doctor cards
and readable specialty links remain available.

Public reads are `/api/doctors/specialties` (fallback `/specialties`) and
`/api/doctors`. Each request has a 12-second deadline, is aborted on unmount,
and can be retried in its own section.

The pregnancy explorer remains a manual illustration; actual gestational age
comes from the signed-in patient's active episode. Testimonials, introductory
figures and contact details are marked as design/demo content. Unavailable
policy pages are not represented by working links.

Tests cover generated script syntax, variable catalog counts, escaped API text,
original CSS/video/timing preservation, account/routing integration, partial
API failure and patient summaries. jsdom does not render the GSAP animations;
visual desktop/mobile verification still requires a browser. Live appointment
and notification E2E additionally require the backend services.
