/**
 * Creates the Daftar pilot feedback form (D-062) and its responses spreadsheet in your Drive.
 *
 * How to run (about 2 minutes):
 *   1. Open https://script.google.com and click "New project".
 *   2. Delete the sample code, paste this whole file, and click Save.
 *   3. Choose the function `createPilotForm` and click Run. Allow access when Google asks.
 *   4. Open View > Logs (or Execution log): it prints the form link and the spreadsheet.
 *   5. Send the form link to pilot testers with docs/pilot/TESTER_SHEET.md.
 *
 * Anonymous: no names, emails or document details. Tasks match docs/pilot/TESTER_SHEET.md.
 */
function createPilotForm() {
  var form = FormApp.create('Daftar pilot: 3-minute feedback');
  form.setDescription(
    'Thank you for trying Daftar. This form is anonymous: please don\'t enter your name, ' +
    'email or any document details.');
  form.setCollectEmail(false);

  form.addMultipleChoiceItem().setTitle('How did you use Daftar?').setRequired(true)
    .setChoiceValues(['Android app', 'Web link on a computer', 'Web link on a phone']);

  var tasks = [
    '1. Create an account and sign in',
    '2. Add your own document by typing its dates',
    '3. Upload the sample photo',
    '4. Find what to renew first, and why',
    '5. Approve a step and add it to your calendar',
    '6. Ask Daftar a question'
  ];
  form.addGridItem().setTitle('How did each task go?').setRequired(true)
    .setRows(tasks)
    .setColumns(['Done on my own', 'Done after help or a hint', 'Not done']);

  form.addTextItem().setTitle('About how many minutes did all six tasks take?')
    .setRequired(false)
    .setValidation(FormApp.createTextValidation().requireNumberBetween(1, 120).build());

  form.addScaleItem().setTitle('How easy was Daftar to use?').setBounds(1, 5)
    .setLabels('Very hard', 'Very easy').setRequired(true);
  form.addScaleItem().setTitle('Would you use Daftar for your real documents?').setBounds(1, 5)
    .setLabels('Never', 'Definitely').setRequired(true);
  form.addScaleItem().setTitle('Did the plan\'s order (what to renew first) make sense?')
    .setBounds(1, 5).setLabels('Not at all', 'Completely').setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('A Family plan covers everyone you sponsor. What would you pay per month?')
    .setRequired(true)
    .setChoiceValues(['Nothing: I would only use a free version', 'AED 5–10', 'AED 11–20',
      'AED 21–40', 'More than AED 40', 'I don\'t sponsor anyone']);

  form.addParagraphTextItem().setTitle('Where did you get stuck or confused?').setRequired(false);
  form.addParagraphTextItem().setTitle('What would make you use it every time something is due?')
    .setRequired(false);
  form.addParagraphTextItem().setTitle('Anything that looked broken? (what you tapped, what happened)')
    .setRequired(false);

  form.setConfirmationMessage('Thank you! You can delete your test account in Privacy › ' +
    'Delete all my data.');

  var sheet = SpreadsheetApp.create('Daftar pilot responses');
  form.setDestination(FormApp.DestinationType.SPREADSHEET, sheet.getId());

  Logger.log('Pilot form link (send this): ' + form.getPublishedUrl());
  Logger.log('Pilot form editor:           ' + form.getEditUrl());
  Logger.log('Responses spreadsheet:       ' + sheet.getUrl());
}
