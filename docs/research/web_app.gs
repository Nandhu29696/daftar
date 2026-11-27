/**
 * Web entry point so the survey steps can be run by calling the deployment URL.
 * Needs create_survey_form.gs and test_survey_data.gs in the same Apps Script project.
 *
 * Every call needs ?token=<WEB_APP_TOKEN>. Without it the app does nothing, because a
 * deployment open to "Anyone" can be called by anyone who finds the URL.
 *
 *   ?action=status&token=…       forms, links and response counts (read only)
 *   ?action=create&token=…       createDaftarForms(), only if the forms don't exist yet
 *   ?action=addTest&token=…      addTestResponses(): 30 survey + 3 sign-up records tagged [TEST]
 *   ?action=deleteTest&token=…   deleteTestResponses(): removes every [TEST] record
 *
 * Set "Execute as: Me" when deploying, so it works in your Drive. When the survey is live,
 * switch the deployment's access back to "Only myself" or archive it.
 */

var WEB_APP_TOKEN = 'PASTE-TOKEN-HERE';

function doGet(e) {
  var p = (e && e.parameter) || {};
  if (WEB_APP_TOKEN === 'PASTE-TOKEN-HERE' || p.token !== WEB_APP_TOKEN) {
    return json_({ok: false, error: 'forbidden'});
  }
  var lock = LockService.getScriptLock();
  if (!lock.tryLock(30000)) return json_({ok: false, error: 'busy, try again'});
  try {
    switch (p.action) {
      case 'status':
        return json_({ok: true, status: status_()});
      case 'create':
        if (findForm_(SURVEY_TITLE)) return json_({ok: true, note: 'forms already exist', status: status_()});
        createDaftarForms();
        return json_({ok: true, note: 'forms created', status: status_()});
      case 'addTest':
        addTestResponses();
        return json_({ok: true, note: 'test records added', status: status_()});
      case 'deleteTest':
        deleteTestResponses();
        return json_({ok: true, note: 'test records deleted', status: status_()});
      default:
        return json_({ok: false, error: 'unknown action'});
    }
  } catch (err) {
    return json_({ok: false, error: String(err && err.message || err)});
  } finally {
    lock.releaseLock();
  }
}

function findForm_(title) {
  try { return openFormByTitle_(title); } catch (err) { return null; }
}

function status_() {
  var out = {};
  [SURVEY_TITLE, SIGNUP_TITLE].forEach(function (title) {
    var form = findForm_(title);
    if (!form) { out[title] = null; return; }
    var responses = form.getResponses();
    out[title] = {
      link: form.getPublishedUrl(),
      responses: responses.length,
      testResponses: responses.filter(isTest_).length,
      spreadsheet: form.getDestinationId()
        ? SpreadsheetApp.openById(form.getDestinationId()).getUrl() : null
    };
  });
  return out;
}

function json_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj))
    .setMimeType(ContentService.MimeType.JSON);
}

/**
 * Run this once from the editor (select "authorize", click Run) so Google asks you to approve
 * access to Forms, Drive and Sheets. It changes nothing. The web app cannot work until then.
 */
function authorize() {
  Logger.log(JSON.stringify(status_(), null, 2));
}
