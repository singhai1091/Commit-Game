/**
 * Builds the "An Engineer's Hardest Choice" story form in one run.
 * Paste into https://script.google.com (New project), then click Run.
 * WARNING: CLEAR_EXISTING = true removes any questions already in the form first.
 */
const FORM_ID = '1b8gNkZp9tQ7FD7jbq9alUbWB_oOqAnkXo6ezEC_H5HI';
const CLEAR_EXISTING = true;

function buildStoryForm() {
  const form = FormApp.openById(FORM_ID);

  if (CLEAR_EXISTING) {
    form.getItems().forEach(item => form.deleteItem(item));
  }

  form.setTitle("An Engineer's Hardest Choice");
  form.setDescription(
    "I'm building a story game about the real life of an engineer: the choices between career, family, money, health and peace of mind that nobody teaches you at college.\n\n" +
    "I'd love to hear one hard decision from your life. It takes about 5 minutes and is completely anonymous. " +
    "With your permission, your story may be adapted (names, places and companies changed) into an event in the game, marked \"Based on a true story\".\n\n" +
    "Thank you for sharing."
  );
  form.setCollectEmail(false);
  form.setLimitOneResponsePerUser(false);
  form.setConfirmationMessage(
    "Thank you! Your story could help thousands of engineers feel less alone. Share this form with an engineer friend who has a story too."
  );

  // Section 1 — About you
  form.addSectionHeaderItem().setTitle('About you (no names)');

  form.addMultipleChoiceItem()
    .setTitle('Your age today')
    .setChoiceValues(['21–24', '25–28', '29–33', '34–40', '41–50', '51 or older'])
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('Your engineering branch')
    .setChoiceValues(['Software / IT', 'Mechanical', 'Civil', 'Electrical / Electronics'])
    .showOtherOption(true)
    .setRequired(true);

  form.addCheckboxItem()
    .setTitle('Where have you worked?')
    .setChoiceValues(['India only', 'Middle East / Gulf', 'Singapore / South-East Asia', 'Europe / UK', 'US / Canada', 'Australia / New Zealand'])
    .showOtherOption(true)
    .setRequired(true);

  // Section 2 — Your story
  form.addPageBreakItem().setTitle('Your story');

  form.addTextItem()
    .setTitle('How old were you when you faced this decision?')
    .setRequired(true);

  form.addParagraphTextItem()
    .setTitle('What was the hardest choice you had to make as an engineer?')
    .setHelpText('Set the scene in a few lines. For example: an onsite offer the month your child was due, a manager asking you to cut a corner, a parent falling ill while you were abroad.')
    .setRequired(true);

  form.addParagraphTextItem()
    .setTitle('What were your options?')
    .setHelpText('List the 2 or 3 paths you were choosing between.')
    .setRequired(true);

  form.addParagraphTextItem()
    .setTitle('What did you choose, and why?')
    .setRequired(true);

  form.addParagraphTextItem()
    .setTitle('What did it cost you, and what did you gain?')
    .setHelpText('Money, career, family time, health, friendships, self-respect: anything.')
    .setRequired(true);

  form.addCheckboxItem()
    .setTitle('Which parts of your life did this decision affect most?')
    .setChoiceValues(['Money', 'Career', 'Family', 'Health', 'Peace of mind'])
    .setRequired(true);

  form.addMultipleChoiceItem()
    .setTitle('Looking back, would you make the same choice?')
    .setChoiceValues(['Yes', 'No', 'Not sure'])
    .setRequired(true);

  form.addTextItem()
    .setTitle('In one line, what would you tell your younger self?');

  // Section 3 — Permission and credit
  form.addPageBreakItem().setTitle('Permission and credit');

  form.addCheckboxItem()
    .setTitle('Permission')
    .setChoiceValues(['I agree that my story may be adapted for the game COMMIT: An Engineer\'s Life. I understand names, places, companies and identifying details will be changed, and my story may be edited for length.'])
    .setRequired(true);

  form.addTextItem()
    .setTitle('Nickname for the game credits')
    .setHelpText('Leave blank to stay uncredited.');

  form.addTextItem()
    .setTitle("Email, if you're happy to be contacted with a follow-up question or a free copy of the game")
    .setHelpText('Kept private. Never shown in the game or shared.');

  // Private response sheet
  const sheet = SpreadsheetApp.create('COMMIT stories (private)');
  form.setDestination(FormApp.DestinationType.SPREADSHEET, sheet.getId());

  Logger.log('Form ready to share: ' + form.getPublishedUrl());
  Logger.log('Responses sheet: ' + sheet.getUrl());
}
