/**
 * Creates the Daftar survey (D-021) and the interview sign-up form (D-022) in your Google Drive.
 *
 * How to run (about 2 minutes):
 *   1. Open https://script.google.com and click "New project".
 *   2. Delete the sample code, paste this whole file, and click Save.
 *   3. Choose the function `createDaftarForms` and click Run. Allow access when Google asks
 *      (it needs to create forms and a spreadsheet in your Drive).
 *   4. Open View > Logs (or Execution log): it prints the links.
 *   5. Share the "Survey link" in community groups. Responses land in the linked spreadsheet.
 *
 * The survey collects no names, emails or document numbers. Interview volunteers leave contact
 * details in a SEPARATE form, linked from the survey's thank-you message, so answers stay anonymous.
 * Questions match docs/research/survey.md.
 */
function createDaftarForms() {
  // ---- Interview sign-up (separate, so survey answers stay anonymous) ----
  var signup = FormApp.create('Daftar: volunteer for a 20-minute interview');
  signup.setDescription(
    'Thank you! Leave a way to reach you and I will message you to book a 20-minute call ' +
    'about renewing documents in the UAE. This is kept separate from your survey answers.');
  signup.setCollectEmail(false);
  signup.addTextItem().setTitle('First name').setRequired(true);
  signup.addTextItem().setTitle('Phone (WhatsApp) or email').setRequired(true);
  signup.addMultipleChoiceItem().setTitle('Which describes you best?').setRequired(true)
    .setChoiceValues([
      'My employer sponsors my visa',
      'I sponsor my spouse, children or parents',
      'I sponsor myself (investor, freelancer, Golden Visa)',
      'I work in HR or as a PRO',
      'Other']);
  signup.addCheckboxItem().setTitle('Best time for a call').setRequired(false)
    .setChoiceValues(['Weekday mornings', 'Weekday evenings', 'Weekends']);

  // ---- Survey ----
  var form = FormApp.create('Renewing your UAE documents: a 4-minute survey');
  form.setDescription(
    "I'm building a free app that reminds UAE residents what to renew and in what order " +
    '(visa, Emirates ID, tenancy, insurance). This survey takes 4 minutes. It is anonymous: ' +
    "please don't enter your name or any document numbers. Answers are used only to design the app.");
  form.setCollectEmail(false);
  form.setProgressBar(true);
  form.setConfirmationMessage(
    'Thank you! If you are happy to talk for 20 minutes about your last renewal, sign up here ' +
    '(kept separate from your answers): ' + signup.getPublishedUrl());

  form.addSectionHeaderItem().setTitle('About you');
  form.addMultipleChoiceItem().setTitle('1. Which emirate do you live in?').setRequired(true)
    .setChoiceValues(['Abu Dhabi', 'Dubai', 'Sharjah', 'Ajman', 'Umm Al Quwain',
                      'Ras Al Khaimah', 'Fujairah']);
  form.addMultipleChoiceItem().setTitle('2. How long have you lived in the UAE?').setRequired(true)
    .setChoiceValues(['Less than 1 year', '1–3 years', '4–10 years', 'More than 10 years']);
  form.addCheckboxItem().setTitle('3. Whose documents do you manage?').setRequired(true)
    .setChoiceValues(['Only my own', "My spouse's", "My children's", "My parents'",
                      "A domestic worker's", "Employees' (HR / PRO)"]);
  form.addMultipleChoiceItem().setTitle('4. Who sponsors your residence visa?').setRequired(true)
    .setChoiceValues(['My employer', 'A family member',
                      'I sponsor myself (investor, Golden Visa, freelancer)', 'Prefer not to say']);

  form.addSectionHeaderItem().setTitle('Renewals');
  form.addCheckboxItem().setTitle('5. In the last 2 years, which of these did you renew?')
    .setRequired(true)
    .setChoiceValues(['Residence visa', 'Emirates ID', 'Passport', 'Tenancy contract / Ejari',
                      'Health insurance', 'Car registration', 'Driving licence', 'None']);
  form.addCheckboxItem()
    .setTitle('6. In the last 2 years, did any of these happen to you or your family?')
    .setRequired(true)
    .setChoiceValues([
      'Missed a renewal deadline',
      'Paid a late fine',
      'Could not renew one document because another had expired (e.g. visa blocked by passport or insurance)',
      'Had a problem at the airport or a government office because a document had expired',
      'Had to visit a typing centre more than once for the same renewal',
      'None of these']);
  form.addMultipleChoiceItem()
    .setTitle('7. If you paid fines in the last 2 years, roughly how much in total?')
    .setRequired(true)
    .setChoiceValues(['None', 'Under AED 500', 'AED 500–2,000', 'AED 2,000–5,000',
                      'Over AED 5,000', "Don't know"]);
  form.addMultipleChoiceItem()
    .setTitle('8. How many hours did your last visa renewal take you in total (forms, visits, waiting)?')
    .setRequired(true)
    .setChoiceValues(['Under 2 hours', '2–5 hours', '5–10 hours', 'More than 10 hours',
                      'Someone else did it']);
  form.addCheckboxItem().setTitle('9. How do you keep track of expiry dates today?')
    .setRequired(true)
    .setChoiceValues(['Phone calendar', 'Notes or spreadsheet', 'Rely on reminders from the issuer',
                      'My employer / PRO tracks them', "I don't track them"])
    .showOtherOption(true);
  form.addScaleItem()
    .setTitle('10. How hard is it to know what to renew first when several documents expire close together?')
    .setBounds(1, 5).setLabels('Very easy', 'Very hard').setRequired(true);

  form.addSectionHeaderItem().setTitle('The app');
  form.addMultipleChoiceItem()
    .setTitle('11. Would you photograph your documents so an app can read the dates for you?')
    .setRequired(true)
    .setChoiceValues(['Yes', 'Yes, if the photos stay on my phone',
                      'Only if I can type the dates myself instead', 'No']);
  form.addCheckboxItem().setTitle('12. Which would help you most? (pick up to 2)').setRequired(true)
    .setChoiceValues(['Reminders before each expiry', 'Telling me the right order to renew things',
                      'A checklist of documents to bring',
                      'Drafted messages to my landlord, insurer or HR',
                      "Managing my family's documents in one place"])
    .setValidation(FormApp.createCheckboxValidation().requireSelectAtMost(2).build());
  form.addMultipleChoiceItem()
    .setTitle("13. For a family plan (all your family's documents, reminders and checklists), what is the most you would pay per month?")
    .setRequired(true)
    .setChoiceValues(['Nothing, only if free', 'AED 5', 'AED 10', 'AED 20', 'AED 30 or more']);
  form.addParagraphTextItem().setTitle('14. Anything else about renewals that frustrates you?')
    .setRequired(false);

  // ---- Responses go to one spreadsheet, a tab per form ----
  var sheet = SpreadsheetApp.create('Daftar survey responses');
  form.setDestination(FormApp.DestinationType.SPREADSHEET, sheet.getId());
  signup.setDestination(FormApp.DestinationType.SPREADSHEET, sheet.getId());

  Logger.log('Survey link (share this):      ' + form.getPublishedUrl());
  Logger.log('Survey editor:                 ' + form.getEditUrl());
  Logger.log('Interview sign-up link:        ' + signup.getPublishedUrl());
  Logger.log('Responses spreadsheet:         ' + sheet.getUrl());
}
