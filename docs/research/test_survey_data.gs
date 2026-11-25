/**
 * Dummy responses for the Daftar survey and interview sign-up, to test the forms and the
 * response spreadsheet BEFORE the survey link is shared.
 *
 * Every dummy record is tagged [TEST]: question 14 of the survey starts with "[TEST]", and the
 * sign-up's first name starts with "[TEST]". Delete them all with deleteTestResponses() before
 * sharing the link. Never report these as survey results.
 *
 * How to run: paste this file into the same Apps Script project as create_survey_form.gs
 * (File > New > Script), save, then run:
 *   addTestResponses()      submits 30 survey responses and 3 interview sign-ups
 *   deleteTestResponses()   removes every [TEST] response from both forms and the spreadsheet
 */

var SURVEY_TITLE = 'Renewing your UAE documents: a 4-minute survey';
var SIGNUP_TITLE = 'Daftar: volunteer for a 20-minute interview';
var TEST_TAG = '[TEST]';

/** Deterministic pseudo-random numbers, so every run produces the same 30 responses. */
function makeRandom_(seed) {
  var state = seed;
  return function () {
    state = (state * 1103515245 + 12345) % 2147483648;
    return state / 2147483648;
  };
}

/** Pick one value using weights: [[value, weight], ...]. */
function pick_(rand, weighted) {
  var total = weighted.reduce(function (s, w) { return s + w[1]; }, 0);
  var r = rand() * total;
  for (var i = 0; i < weighted.length; i++) {
    r -= weighted[i][1];
    if (r < 0) return weighted[i][0];
  }
  return weighted[weighted.length - 1][0];
}

/** Each option is included independently with its probability; `none` is used if nothing is. */
function pickSome_(rand, options, none, max) {
  var chosen = options.filter(function (o) { return rand() < o[1]; })
                      .map(function (o) { return o[0]; });
  if (max && chosen.length > max) chosen = chosen.slice(0, max);
  return chosen.length ? chosen : [none];
}

/** Finds a form created by create_survey_form.gs, by its title, in your Drive. */
function openFormByTitle_(title) {
  var files = DriveApp.getFilesByType(MimeType.GOOGLE_FORMS);
  while (files.hasNext()) {
    var file = files.next();
    if (file.getName() === title) return FormApp.openById(file.getId());
  }
  throw new Error('Form not found: "' + title + '". Run createDaftarForms() first.');
}

/** Map question number ("1." … "14.") to the form item. */
function itemsByNumber_(form) {
  var map = {};
  form.getItems().forEach(function (item) {
    var m = /^(\d+)\./.exec(item.getTitle());
    if (m) map[m[1]] = item;
  });
  return map;
}

function fakeSurveyAnswers_(rand, n) {
  var emirate = pick_(rand, [['Dubai', 45], ['Abu Dhabi', 20], ['Sharjah', 20], ['Ajman', 8],
                             ['Ras Al Khaimah', 4], ['Fujairah', 2], ['Umm Al Quwain', 1]]);
  var manages = pickSome_(rand, [["My spouse's", 0.35], ["My children's", 0.4],
                                 ["My parents'", 0.08], ["A domestic worker's", 0.12],
                                 ["Employees' (HR / PRO)", 0.07]], 'Only my own');
  var problems = pickSome_(rand, [
    ['Missed a renewal deadline', 0.35],
    ['Paid a late fine', 0.25],
    ['Could not renew one document because another had expired (e.g. visa blocked by passport or insurance)', 0.3],
    ['Had a problem at the airport or a government office because a document had expired', 0.1],
    ['Had to visit a typing centre more than once for the same renewal', 0.4]], 'None of these');
  var paidFine = problems.indexOf('Paid a late fine') >= 0;
  return {
    '1': emirate,
    '2': pick_(rand, [['Less than 1 year', 10], ['1–3 years', 30], ['4–10 years', 40],
                      ['More than 10 years', 20]]),
    '3': manages,
    '4': pick_(rand, [['My employer', 65], ['A family member', 15],
                      ['I sponsor myself (investor, Golden Visa, freelancer)', 15],
                      ['Prefer not to say', 5]]),
    '5': pickSome_(rand, [['Residence visa', 0.8], ['Emirates ID', 0.8], ['Passport', 0.3],
                          ['Tenancy contract / Ejari', 0.6], ['Health insurance', 0.7],
                          ['Car registration', 0.4], ['Driving licence', 0.15]], 'None'),
    '6': problems,
    '7': paidFine
      ? pick_(rand, [['Under AED 500', 35], ['AED 500–2,000', 40], ['AED 2,000–5,000', 15],
                     ['Over AED 5,000', 5], ["Don't know", 5]])
      : pick_(rand, [['None', 90], ["Don't know", 10]]),
    '8': pick_(rand, [['Under 2 hours', 15], ['2–5 hours', 35], ['5–10 hours', 25],
                      ['More than 10 hours', 10], ['Someone else did it', 15]]),
    '9': pickSome_(rand, [['Phone calendar', 0.35], ['Notes or spreadsheet', 0.15],
                          ['Rely on reminders from the issuer', 0.45],
                          ['My employer / PRO tracks them', 0.25]], "I don't track them"),
    '10': pick_(rand, [[1, 5], [2, 15], [3, 30], [4, 30], [5, 20]]),
    '11': pick_(rand, [['Yes', 30], ['Yes, if the photos stay on my phone', 40],
                       ['Only if I can type the dates myself instead', 20], ['No', 10]]),
    '12': pickSome_(rand, [['Reminders before each expiry', 0.6],
                           ['Telling me the right order to renew things', 0.45],
                           ['A checklist of documents to bring', 0.3],
                           ['Drafted messages to my landlord, insurer or HR', 0.15],
                           ["Managing my family's documents in one place", 0.35]],
                    'Reminders before each expiry', 2),
    '13': pick_(rand, [['Nothing, only if free', 35], ['AED 5', 20], ['AED 10', 25],
                       ['AED 20', 15], ['AED 30 or more', 5]]),
    '14': TEST_TAG + ' Dummy response ' + n + ' of 30. Not real data.'
  };
}

function answerItem_(item, value) {
  switch (item.getType()) {
    case FormApp.ItemType.MULTIPLE_CHOICE:
      return item.asMultipleChoiceItem().createResponse(value);
    case FormApp.ItemType.CHECKBOX:
      return item.asCheckboxItem().createResponse(value);
    case FormApp.ItemType.SCALE:
      return item.asScaleItem().createResponse(value);
    case FormApp.ItemType.PARAGRAPH_TEXT:
      return item.asParagraphTextItem().createResponse(value);
    case FormApp.ItemType.TEXT:
      return item.asTextItem().createResponse(value);
    default:
      throw new Error('Unsupported item type for "' + item.getTitle() + '"');
  }
}

function addTestResponses() {
  var survey = openFormByTitle_(SURVEY_TITLE);
  var items = itemsByNumber_(survey);
  var rand = makeRandom_(20261125);

  for (var n = 1; n <= 30; n++) {
    var answers = fakeSurveyAnswers_(rand, n);
    var response = survey.createResponse();
    Object.keys(answers).forEach(function (num) {
      if (!items[num]) throw new Error('Question ' + num + ' not found in the survey.');
      response.withItemResponse(answerItem_(items[num], answers[num]));
    });
    response.submit();
  }

  var signup = openFormByTitle_(SIGNUP_TITLE);
  var signupItems = signup.getItems();
  var volunteers = [
    [TEST_TAG + ' Sample A', 'test-a@example.com', 'My employer sponsors my visa', ['Weekday evenings']],
    [TEST_TAG + ' Sample B', 'test-b@example.com', 'I sponsor my spouse, children or parents', ['Weekends']],
    [TEST_TAG + ' Sample C', 'test-c@example.com', 'I work in HR or as a PRO', ['Weekday mornings']]
  ];
  volunteers.forEach(function (v) {
    var r = signup.createResponse();
    for (var i = 0; i < signupItems.length; i++) r.withItemResponse(answerItem_(signupItems[i], v[i]));
    r.submit();
  });

  Logger.log('Added 30 test survey responses and 3 test sign-ups, all tagged ' + TEST_TAG + '.');
  Logger.log('Remove them with deleteTestResponses() before sharing the survey link.');
}

/** True when any answer in the response starts with the [TEST] tag. */
function isTest_(formResponse) {
  return formResponse.getItemResponses().some(function (ir) {
    var v = ir.getResponse();
    return typeof v === 'string' && v.indexOf(TEST_TAG) === 0;
  });
}

function deleteTestResponses() {
  var removed = 0;
  [SURVEY_TITLE, SIGNUP_TITLE].forEach(function (title) {
    var form = openFormByTitle_(title);
    form.getResponses().forEach(function (r) {
      if (isTest_(r)) { form.deleteResponse(r.getId()); removed++; }
    });
    // Linked spreadsheet rows are not removed with form responses, so delete them too.
    var sheetId = form.getDestinationId && form.getDestinationId();
    if (!sheetId) return;
    SpreadsheetApp.openById(sheetId).getSheets().forEach(function (sheet) {
      var values = sheet.getDataRange().getValues();
      for (var row = values.length - 1; row >= 1; row--) {
        var hasTag = values[row].some(function (cell) {
          return typeof cell === 'string' && cell.indexOf(TEST_TAG) === 0;
        });
        if (hasTag) sheet.deleteRow(row + 1);
      }
    });
  });
  Logger.log('Deleted ' + removed + ' test responses and their spreadsheet rows.');
}
