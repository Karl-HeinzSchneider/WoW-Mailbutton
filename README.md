# Mailbutton

Small World of Warcraft addon to add buttons to the mailbox to speed up sending mail - just click one of the buttons and the name will be set as mail recipient!

## Usage

### Mailbox

- Open Mailbox >> Send Mail
- Use "+" to add a Mailbutton (opens dialogue popup)
- Check "Own character" for your alts; leave it unchecked for somebody else's character. Add an existing name again to update its flag.
- Logging in with Mailbutton enabled saves the current character as your own. Buttons sort alphabetically within three groups: your characters, unknown ownership, then somebody else's characters. Existing names stay unknown until identified.
- Use "-" to show the remove buttons, then remove the ones you don't need ("Undo" brings them back)
- Press a Mailbutton to set the mail recipient to the corresponding character name
- Press "Clear" to clear the mail recipient
- With more than 8 Mailbuttons, use "<" and ">" to switch pages or the search box to find a name

### Options

Open via the gear button, `/mb` or Settings >> AddOns >> Mailbutton.
Here you can edit the whole list (one name per line) and import/export it.
Saved ownership stays attached to retained names. New names from imports or commands have unknown ownership; the plain text export contains names only.

### Command Line

- type `/mb` to open the options
- type `/mb help` to show the command list
- type `/mbadd charactername` to add a Mailbutton for charactername
- type `/mbremove charactername` to remove the Mailbutton for charactername

On WoW Forever, names have a first and last name, e.g. `/mbadd Sylvanas Windrunner`.

## Compatibility

Works on Classic Era, Anniversary, Mists Classic, Retail and WoW Forever.

Developed for the default Blizzard UI, but should work on any UI.
