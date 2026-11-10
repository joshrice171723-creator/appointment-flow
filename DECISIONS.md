# Decisions

## PMS-related decisions

I chose to keep the practice management system (PMS) read-only. If you acquire a clinic, you may not be able to change its software, especially if it is online software as a service. I wanted to keep that constraint for this project, so the app has its own database and reads the separate dental database using the supplied tables.

Looking at the supplied database, I saw a few things that needed to be handled.

1. **Free-text phone numbers.** That's a red flag. I made sure the seed data included formatting variations and junk so the app had to handle it.
2. **Adult recipients.** If the patient is under 18, direct the message to the responsible adult. A child might be afraid of the dentist and never remind the parent. I also check that the adult is authorized in this system. A guarantor ID by itself isn't enough. If the birthdate is missing, don't guess the patient's age. Create a front-desk task to verify it.
3. **Language.** When the preferred language is missing, default to English. I also handled Spanish. I chose two languages to demonstrate that I saw the issue without expanding the take-home further.

## User-facing design choices

My design principle is "Know at a glance, and understand in a click."

The assignment identifies three audiences, so I gave patients, front-desk staff, and operations leadership separate entrances. The reviewer can experience the workflow from each person's perspective.

For front-desk staff, I organized the experience around three places.

1. **Active work.** What needs attention now, why it needs attention, and who owns it. Claiming an item moves it to In progress so teammates can avoid duplicate calls.
2. **Resolved.** What has been handled, including the outcome and who resolved it.
3. **Appointments.** A date-based view of the schedule, patient replies, confirmation status, and the outcome recorded in the PMS.

I kept the cards brief so staff can scan the queue quickly. Clicking a card reveals the conversation, appointment details, and activity history needed to act.

## Keeping the scope in proportion

I used AI to explore a bigger version first, then cut it back for the take-home. Y'all asked for proportion, so I went through what I'd built and asked what each person actually needed to do.

1. **Front desk.** I cut time tracking but kept more detail here because staff would use it throughout the day. If a patient replies NO, staff need to read the reply and know whether someone else is handling it. That's why I kept the work queue, case ownership, and follow-up history.
2. **Leadership.** I removed communication-cost reporting and on-time arrival metrics. I kept the clinic comparison and the appointment outcomes we could actually show. If the page feels sparse, that was deliberate. I wanted someone to get the big picture quickly.
3. **Patients.** I removed the email portal. It added another place for the patient to go when a reply could do the job. I kept replies simple and gave the front desk a way to handle anything that needed a person.
4. **The person reviewing this.** I kept the interactive demo to two clinics and removed the demo clock, feature-pilot/settings controls, and Demo Tools section. I wanted y'all to follow a reminder, a patient reply, and a front-desk follow-up without working through extra screens.

## Demo data and scale

I used the same Demo Patient name with the actual database ID so the reviewer can follow the same person across screens. I thought a bunch of random names would make that harder.

I kept the larger workload in a separate benchmark. It uses 60 locations with 4,000 appointments a day over 14 operating days, or 56,000 appointments total. It checks a 4,000-message batch and verifies that running it again does not send duplicates. The sender is simulated, so this measures application and database work.

## Assumptions

1. **Appointment status.** The supplied status field has no explicit canceled value. Based on "Sometimes staff break the old appointment and create a new one instead," I treated **unscheduled** as canceled and **broken** as rescheduled. These are demo assumptions.
2. **Staffing.** The demo assumes clinics are staffed Monday through Saturday.
3. **Messaging permission.** Permission is granted until revoked.

## When the messages go out

1. **Daily sending.** Messages go out at 10 AM in the clinic's own time zone, with same-day catch-up before 6 PM. If a whole day is missed, the next daily run can catch up before the appointment starts. I combine overdue steps into one message. That can mean sending the day-before reminder on the appointment day if it has not started yet. I'd rather send one useful reminder late than skip it because the system was down.
2. **Seven days before.** Send the first request by text. If text cannot be used, use email instead.
3. **Six days before.** If nobody answered the text, send an email. If they already responded, skip it to avoid another message and its cost.
4. **Three days before.** If there is still no reply or confirmation, send another request.
5. **One day before.** Send a short courtesy reminder to confirmed patients without asking for another reply. Ask unconfirmed patients to confirm. Agreeing to come and remembering to come are two different things.
6. **Replies needing a person.** If a patient replies with a problem, stop the automatic messages and send the work to the front desk.

## Contact permissions and message content

- I keep text and email permissions separate. If one channel is unavailable, use the other permitted channel. If a patient texts STOP, that clinic does not text that number again.
- Messages contain the clinic, date, and time. I left out patient names, procedures, and links to limit the information sent.

## Matching a reply to the right appointment

A short yes can confirm an appointment only when it clearly matches one appointment. If the same phone number covers more than one patient or appointment, I don't guess. That goes to the front desk. So do NO, "yes but call me," and unclear replies.

I could use AI for reply interpretation, and I would probably use JEV in that case. For this take-home, I chose programmatic checks. Anything beyond a recognized affirmative reply gets reviewed.

If the appointment time changes, the old confirmation no longer counts. The patient has to confirm the new time. A provider or appointment-length change leaves the confirmation in place because the agreed time has not changed.

Saying yes is not the same as showing up. The leadership numbers keep those separate. A yes records confirmation. The PMS status records the appointment outcome.

## Vendor choice

For real sending, I would start with Twilio for text messages and Amazon SES for email.

- Twilio says SendGrid is not a HIPAA-eligible service and that it cannot sign a business associate agreement (BAA) for SendGrid. It says customers should not use SendGrid for protected health information. [SendGrid policy](https://www.twilio.com/docs/sendgrid/ui/account-and-settings/hipaa-compliant)
- Amazon SES is on AWS's HIPAA-eligible services list. Using it for protected health information requires an AWS BAA and appropriate configuration. [AWS eligibility and requirements](https://aws.amazon.com/compliance/hipaa-eligible-services-reference/)

Before using them for real, somebody needs to check Apex's contracts, pricing, and BAA requirements, including replies and logs as well as outgoing messages.

Cost matters here. At 4,000 appointments a day, the messages add up fast, especially if this grows to more than 1,000 locations. I've seen a small feature turn into a large vendor bill at WeInfuse. I think Dynamsoft's PDF-scanning work was one example, but it has been a couple of years, so I would want to verify that memory before relying on the specific example. [Dynamsoft](https://www.dynamsoft.com/)

## Why I added a project-context map

Page 5 of the take-home assessment asks for clarity.

> Clarity. Someone on our team could pick up your code and your notes next month and keep going.

I added [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) to help the reviewer find the code, understand the choices I made, and see what changed.

## Human-readable code and what this exercise helped me see

I went through the code myself because it's downright disrespectful to send this off and expect y'all to read it if I hadn't. I also need to be able to defend it. It worked, but it was the worst thing ever to read. It wasn't up to my standards. Asking AI for specific improvements was time-consuming and wasn't getting me far enough, so I had it help build a rubric for human readability, guided by people I respect, including Sandi Metz. Back at WeInfuse, I used to quote a few of her programming mantras.

After some time away from coding, I stepped back in and leaned heavily into AI. I've been working independently since incorporating it into my workflow. I focused on building AI systems, product behavior, and user experience without spending enough time reading the code underneath. I hadn't had the same need to hand it to teammates for review and maintenance. This assignment exposed that gap.

Given the full seven days allowed for the assessment, I used the remaining time to review the code and improve my evaluation harness and readability guide. I could have submitted a functional version earlier, but I wanted to spend that time on how another developer would understand and change it. That developer might be me a few months from now, and you should always be kind to your future self.

The AI-assisted review and implementation history is recorded in [AI_USAGE.md](AI_USAGE.md).

## If I had another week

1. **Make this smaller.** Y'all specifically asked for proportion. I'd go back through the code, screens, and notes and cut what doesn't need to be there.
2. **Refine the coding guide.** I used books like *Eloquent Ruby*, *Practical Object-Oriented Design in Ruby*, and *99 Bottles of OOP* to give the readability review a foundation. The current guide is too large. I'd go through the books chapter by chapter myself, cherry-pick the principles I want in my workflow, and check the older advice against current Ruby and Rails practices. Some guidance may need updating or may simply not fit how I want to build. I want a smaller guide where I understand and can explain why each rule earned its place.

I also want to thank y'all for this exercise. It helped me identify something worth improving in how I work.
