# Changelog

## 19.0.0

FoxyOS 19: everything on every screen has been drawn again, and typing works
the way you expect. Every device installs it by itself after 30 seconds
unless somebody presses Cancel & Delete. Nothing the servers say to each
other has changed, so the order does not matter. A Pocket that has not
updated yet keeps the apps it has, and they keep working.

**Text boxes show what you type.** A box grows as you write and follows the
cursor when it is full, so the words you are typing are always on the screen.
Tap in the text to put the cursor there; the arrow keys, Home, End, Delete
and pasting work. On a Pocket or a computer you type on your keyboard; the
one drawn on the screen is for monitors, and behind "abc" everywhere else.

**Write where you read.** Messages, Yap! and replies are typed in the box at
the bottom of the page, with a send button beside it. There is no separate
page for a text any more.

**One page instead of ten questions.** An event, a product, a border, a
pickup point, a new PIN: everything it needs is on one form, and a mistake is
pointed out on the spot with the rest kept.

**A new look, everywhere.** Rounded buttons and cards, big numbers for what
matters, a colour and a letter for every person and shop, real lists with a
scroll bar, and pages that say what to do when there is nothing on them yet.
It is the same on a Pocket, a Delivery Terminal, an Event Kiosk, a Border
Controller, the Admin Terminal, CCG Home, CCG Casino, a Music Player, the
Radio Broadcaster and every server.

**The wheel and the keyboard work.** Every list scrolls with the scroll wheel
and the arrow keys. Backspace goes back, Tab and Enter move through a form.
Messages like "Saved" slide in along the top and no longer stop the page.

**A roulette table.** The CCG app shows the whole table: type what a bet is
worth and tap where it goes, up to eight at once, and tap one again to take
it off. My Casino, a table's controls, its music and its Trivia are new
pages, and Home Mode's pairing code is typed right on its page.

**Tabs on the last row.** On every device but the Pocket the tab bar sits on
the bottom row, with a row more for the page. The CCG Casino's own screen has
tabs now, and CCG Home keeps its settings behind one button.

**Easy Deployment, redrawn.** Installing, searching and the operator's code
have the same look as the rest.

**Moved.** FoxMail's Write tab is a **+ New** button; INVT's pull-down
drawer is a **Tickets** tab; Internet's Recent tab is part of **Browse**; an
event's presale and FoxyCloud+ days are on one **Sale** form; and codes at a
door, a gate or a pickup counter are typed on the page itself.

## 18.4.1

FoxyOS 18.4.1 fixes what 18.4.0 got wrong. Every device installs it by
itself after 30 seconds. A Music Player stuck on an error since 18.4.0 needs
restarting once (hold Ctrl+R); it then updates on its own.

**The new Music app now opens.** The 18.4.0 update was installed by each
device's 18.3.1 updater, whose list of a Pocket's and a Music Player's files
had no lib/musicui.lua -- so it never came, the Music app said to update to
18.4, and Music Players stopped at start-up. 18.4.1 brings it. Releases now
also say which files each kind of device needs, so a file added later reaches
devices whose updater has never heard of it; a Pocket also fetches anything
missing when it starts and on Settings > Updates > Check now, without asking;
and a Music Player missing it says so and fetches it instead of stopping.

**Up to 30 apps.** "No room for it" was never about space: a Pocket held 12
apps at most, a number from 8.3, and Foxy now brings seven of its own. It
holds 30 now, and says so when it is full; "No room on this Pocket" only when
the disk really is full, and otherwise what went wrong.

**Covers draw as they were painted.** A screen can draw two colours in each
2x3 block of pixels. The Cover Creator let you paint three, and the third
came out as something else once the cover was saved. It now keeps to two as
you paint -- the colour you paint stays, the block's other pixels take the
most common of the rest -- so what you see is what you get. Icons too. Covers
you made already look the same as before; redraw any that look off.

## 18.4.0

FoxyOS 18.4: a new Music app, on Pockets and Music Players alike, genres,
mixes and charts, and square covers. Update the Bank (Core and Vault) first,
then the Music Server, then the App Server, then Pockets and Music Players.
A device on 18.3.1 installs it by itself after 30 seconds unless somebody
presses Cancel & Delete; one still on 18.3.0 needs Install pressed.

**A new Music app.** Three tabs in a bar of their own along the bottom --
**Music**, **Search** and **Me** -- and what is playing along the top: tap it
for Now Playing, where you also choose which Music Player plays. Every page
scrolls with the scroll wheel. Apps no longer have to use the standard tab
bar; Music is the first that does not.

**Music** is yours first -- Recently Played, Favorites and Replayed (what you
play again and again) -- then New Music, Popular, Radio Hits, the Charts,
the Mixes and everybody's playlists, each a row of covers turned with its
< >. Scroll on and every song in the library follows. **Search** has a box
on top and, under it, every genre (tap one for its songs and its mix) and
every artist. **Me** is your plan, your Artist Profile if you have one, and
every playlist of yours, private ones too; **+ New playlist** is here now.

**Artists live in Music.** Every profile is found on Search, or by tapping
an artist's name on a song: in a list, under a cover, or on Now Playing.
Music for Artists keeps **You** and **Upload**, and its Artists tab became
**Songs**.

**Genres.** Every song now gets a genre when it is uploaded: one there is,
or a new one made there and then. Songs from before have none until their
uploader or artist gives them one (Music for Artists → Songs), or the Music
Server's operator does (a track → GENRE).

**Made by Foxy, every day.** **Top Songs** (the most played this week) and
**Top Artists** (the week's biggest artists, a song each) are worked out
once an in-game day. Every genre has a **Mix**: fifteen of its songs,
picked and shuffled afresh each day when it has more.

**Square covers.** Covers are 12x12 now, square on the screen. The 16x12
covers from 18.3 are wiped once when the Music Server updates. Draw them
again in Music for Artists → Songs (your uploads, and any song that credits
your profile, the Music Server's too), on the Music Server's track and radio
screens, and on a broadcaster's Station page.

**The Music Player** shows the same Music, Search and Me as a Pocket, with
its Radio tab beside them. Every song as a list and Offline Listening's
downloads are under **Me** (and on the Music tab while the Music Server is
off), with **Upload a song** and **Sign out**. Its uploads ask for a genre
too.
## 18.3.1

FoxyOS 18.3.1: updates install by themselves again, and every device plays
the Pocket's circles while it updates. Nothing else changes. Update the Bank
(Core and Vault) first, then everything else; this is the last update that
needs somebody to press Install on each device.

**Auto-updates are back, with time to say no.** When a release is down,
every device still asks -- the whole screen at start-up, a banner while it
runs -- but now with a countdown: nobody pressing anything for 30 seconds
installs it. **Cancel & Delete** is still a no, and a release said no to is
not asked about again for half an hour. Pockets too, betas included for a
Pocket signed up to them. An update found at start-up by Easy Deployment
counts down the same way; a first install from Easy Deployment still waits
for its answer.

**The circles, everywhere.** Every device now plays the Pocket's circles in
its own main colour while a release comes down, where it used to blink FOXY,
and a few seconds of them once it is installed (a Pocket keeps its fifteen).
Easy Deployment plays them for every program it installs.

## 18.3.0

FoxyOS 18.3: Music for Artists, covers, playlists and a new Library. Update
the Bank (Core and Vault) first, then the Music Server, then the App Server
(it lists the new app), then Pockets, Music Players and Radio Broadcasters.
Every one of them asks first: press Install on each.

**Music for Artists.** A new app by Foxy, on every Pocket. Uploading left
the Music app for it: a song from the Pocket, dropped on its screen or from
FoxyCloud, with its title, everybody it credits ("Ana, Kit & Noa", "feat."
and "x" work too) and a cover drawn there and then. **You** is your Artist
Profile: a name, a line about you and a cover, and what it adds up to: your
songs, today's listeners, plays, and the radios and stations that play you.
**Artists** is every profile, busiest first, searchable, each in full.

**Every credit is a profile.** Upload a song by somebody else and each
artist it credits gets an Artist Profile, nobody's yet. Whoever makes a
profile with that name first takes it, songs and all; a profile somebody
owns cannot be taken. Daily listeners are the accounts that heard one of
their songs that in-game day, on a Music Player or on a radio. A Radio+
station's frequency shows on the profiles it plays; other stations show by
name only, since they are meant to be found on the dial.

**Covers.** Songs, playlists, State Radios and stations have covers: 16 by
12 pixels, drawn like an app icon but bigger, in the Cover Creator. A song's
uploader, or an artist it credits, can change it from Your uploads. State
Radio covers are drawn on the Music Server's radio screen (**COVER**); a
station's on its broadcaster's Station page.

**A new Now Playing.** The cover on the left (the song's, or else the
radio's), the title, artist and the rest on the right, and a heart that
puts the song in Your Favorites. The Music Player's own screen shows the
cover too.

**Playlists.** Music → Library → **+**: name it, draw its cover, tick its
songs (up to 100). Playlists are public unless you make them private, and
show on the Playlists row. Yours can be renamed, given a new cover, refilled or
deleted; anybody can play a public one. Up to 20 each.

**The Library, in rows.** New Music, Popular, Your Favorites, Radio Hits
(songs radios played), Recently Played and Playlists, each a row of covers
with its own < > arrows, two across on a Pocket. ^ v or the scroll wheel
move the page. **Search** still lists every song, sorted. FoxyMusic+ has a
**Plus** tab of its own.

## 18.2.0

FoxyOS 18.2: the Radio Broadcaster, Radio+, the Radio app and Company Money.
Update the Bank (Core and Vault) first, then the Music Server, then Music
Players, CCG Casinos and Pockets. Every device now asks before it installs
an update: somebody has to press Install on each one, the Bank included.

**Radio Broadcasters.** Anybody with a company can run a radio station: an
Advanced Computer with a modem, set up in Easy Deployment (Radio
Broadcaster). It starts with a radio tower sending out rings in the
station's colour, RADIO with the tower as its A, and one last ring that
takes the screen. A station is on a frequency of its own, 87.5 to 108.0,
and on no list: listeners find it on the dial, or hear about it. The
broadcaster decides everything: a playlist of songs, host breaks, ad
breaks and giveaways with their prize, which plays down in order (or loops),
skip, its name, colour and frequency. With nothing queued and no Radio+, it
is static; and without Radio+ it is on the air only while its broadcaster
computer is on.

**Ad breaks earn Company Money.** An ad break pays the station's company 25
for every account listening, once every 10 minutes at most per station.
Each account counts once however many players it has, and the company's
owner never counts. A station's giveaways are paid out of its Company Money,
which holds the prize from when the lines open until the draw.

**Radio+.** The company's subscription, not a person's: 100 every 15 days
out of Company Money, started on the broadcaster's Station page. The
station plays round the clock on its own, from songs, hosts and ads you pick
or the whole library; it is advertised on the State Radios; one Radio+
station a day is Featured in everybody's Favorites; listeners can save it;
and a .dfpwm dropped on the broadcaster goes straight into the playlist
(Quick Upload), plays once and is never kept.

**The Radio app.** Radio left the Music app for an app of its own, by Foxy.
Dial: the frequency in big numbers, a slider and < > (a tenth) << >> (a
whole one). Between stations is static; landing on one shows it and your
Music Player starts playing it. Favorites: the State Radios, today's
Featured station and the Radio+ stations you saved. A Music Player's own
Radio tab is the same, compact, scrolling when it does not fit.

**Company Money.** A company's own account at the Bank, in the Company app's
new Money tab. Till sales, store orders, CCG Casino results and ad breaks
go into it rather than to the owner, and it pays CCG wins, radio giveaways
and Radio+. The owner pays out any amount to anybody, themselves included,
with their PIN, or puts money in. A CCG Casino's balance became its
company's Company Money. Discounts moved into the Store tab to make room.

**Every update asks.** Every device downloads a release and asks Install or
Cancel & Delete before anything changes: at start-up on the whole screen,
for a minute; while it runs, as a banner across the top. Nobody answering
counts as no for now, so a server restarting with nobody there boots what
it has, and a release said no to is not downloaded again for half an hour.
Easy Deployment asks too, after downloading and before installing. The
Pocket's "Install automatically" is gone.

## 18.1.0

FoxyOS 18.1: Trivia at the CCG Casino, and controls on the CCG Casino's own
computer. Update the Bank (Core) first, then the CCG Server, then every CCG
Casino, then Pockets. A CCG Server updated before the Bank cannot take a
Trivia stake: the Bank answers that it does not know the action.

**Trivia.** A sixth game at the CCG Casino: a question, four answers, A to
D. All or nothing: the first answer you lock in is your stake, every right
answer makes your pot 1.5x, and one wrong answer loses all of it. Take the
pot whenever you like between questions (TAKE in the CCG app); it is held
for a day like any CCG win. Ten right in a row is paid out for you (about
57x the stake), which is also the most a casino can lose to one player.
Leaving the table takes your pot, and so does the table moving on to another
game. Sitting a question out leaves the pot where it is. Nobody else sees
your answer until bets close.

**Trivia mode.** Turned on in My Casino (or on the table's own computer),
the table skips the wheel and asks question after question for as long as
it runs. It asks about one topic or goes round all of them: general
knowledge, science, geography, history, sports, music, film and TV, video
games, animals, computers, Minecraft, or your company's own questions.

**Where the questions come from.** Open Trivia DB, while the CCG Server's
HTTP can reach opentdb.com (set ccg_trivia_online = false to stop). With no
internet, 108 built-in questions across the same topics. And your own: write
them one at a time in My Casino > a table > TRIVIA > Our questions, or drop a
.txt file on the table's computer, one question a line:
`Question | right answer | wrong | wrong | wrong`, with `# Topic` lines
between. Lines that are not questions are listed back with why. Up to 300
per company, shared by all its tables.

**The CCG Casino's own computer.** Everything My Casino has, except the
money: Auto, be the dealer and NEXT, the game, Trivia mode and its topic, and
the music (stop, volume, next song). Behind the owner's PIN, and locked again
after a minute untouched (ccg_console_lock_seconds), handing the dealer back.
Locked, it shows the time, the table and its code, and takes no files. A
table set up before 18.1 asks once whose it is.

**Casino limits.** A Trivia pot counts against the casino's credit limit at
its worst case, so a casino with no money in it takes about 175 in Trivia
stakes at once on the default 10,000 credit. Putting money in raises that.

## 18.0.0

FoxyOS 18: FoxyMusic+, a Music Server that does not need the Bank, Offline
Listening, the Pocket Desktop and a new way to set up a Pocket. Update the
Bank (Core and Vault) first, then every Cloud Server, then the Music Server,
the App Server, Music Players and Pockets. A Music Server updated before the
Cloud Servers cannot store new songs until they catch up.

**FoxyMusic+.** Music on its own: 100 every 5 days, less than FoxyCloud+.
Unlimited songs, unlimited uploads and Offline Listening. Join it in the
Music app (Upload tab, FoxyMusic+) with your PIN. It is listed, renewed and
cancelled with your other subscriptions, and a cancelled one lasts until the
day you paid for. FoxyCloud+ still has unlimited songs and uploads, but
Offline Listening is FoxyMusic+ only.

**Offline Listening.** With FoxyMusic+, tap v beside a song in a Music
Player's Library to keep it on that player (16 MB a player). A kept song
plays from the player's own disk. While the Music Server is off, the Library
shows what is kept and plays it from the player's screen, with pause and
next. Kept songs play for 10 days after the Music Server last confirmed your
FoxyMusic+, and they are deleted when it says the plan has ended or when the
player signs out.

**The Music Server works without the Bank.** It puts songs straight on the
Cloud Servers and hands out its own tickets. A Cloud Server checks them with
the Music Server the Bank named. It remembers who signed in and what their
plan allows, and counts songs and uploads itself. With the Bank down, radios
play on, library songs play and are counted, a Pocket that signed in within
12 hours is still believed, and uploads still go in. Songs from FoxyOS 17
move onto the Music Server's own pieces in the background. Music Players and
Pockets remember which computer the Music Server is, so they find it when
the Bank cannot tell them. The Bank is still needed to register the Music
Server once, for a Music Player's first sign-in, for phone numbers and for
giveaways.

**Radios without the Bank.** A radio keeps playing when the Bank is down.
Giveaway clips are left out of the breaks until it is back, instead of
opening a giveaway nobody could be paid for. A giveaway asked for in the
meantime comes at the first break after.

**The Pocket Desktop.** On a standing computer, not a pocket computer, the
Pocket can be a desktop, with nothing extra to download. Every app opens in
a window of its own and keeps running behind the others. Windows move by
their title, minimise, maximise and close. An app with tabs has them down a
sidebar instead of the bar along the bottom. The taskbar has Start (Search,
Notifications, Settings, Lock, Phone layout, Close Pocket), a button for each
window, the music and the clock. With a speaker beside the computer, the
desktop is a Music Player of its own, "Your Name's Desktop" in the Music
app, and plays right there. Without one, the taskbar shows and controls your
Music Player. A bigger screen than a Pocket's is asked once at start, and
Settings has a Pocket Desktop switch. The desktop locks over every window.

**Till Mode needs the Pocket Desktop.** Till Mode starts only on the Pocket
Desktop, where it takes the whole screen (no title, taskbar or other
windows) and never locks. Leaving still asks for the PIN, and Ctrl+T does
not close it. On a handheld Pocket the Sell tab still works, and Till Mode
says to use a computer.

**Setting up a Pocket.** A step at a time: hello, your Foxy Account, your
colour, a free phone number, then you're all set. Then the interactive
guide: the Home Screen lights up one thing at a time, points at it and waits
for you to tap it. Skip ends it, and Settings, How Pocket Works, starts it
again.

**Downloads pop up.** An app you get from the App Browser takes you straight
to the Home Screen, turned to its page, and its icon pops up in its spot.

**Fixes.** Cancel buttons in FoxyCloud and INVT were cut off on a Pocket
("Cancel i"). A new FoxyMusic+ shows in the Music app straight away: the
Music Server asks the Bank again whenever the app asks who you are.

## 17.0.0

FoxyOS 17. Everything from the three betas, finished, and music, radios,
phone numbers and two FoxyCloud+ tiers. Update the Bank (Core and Vault)
first, then the App Server, the CCG Server, the Cloud Servers and every CCG.
Then set up a Music Server and Music Players with Easy Deployment. Coming
from 16.3.1: your CCG asks once whether it is CCG Home or a CCG Casino.

**Music.** Songs are DFPWM1a now, and MIDI is only for a CCG Casino. A new
Music Server keeps the Music Library, with every song's pieces on the Cloud
Servers. Import songs on the Music Server itself (drop .dfpwm files on its
screen, or from a disk), with the name to credit. Anybody can upload from a
Music Player or the Music app, with their own name on the track.

**Radios.** The Music Server's Radios tab makes stations, each with a name,
a colour and its own phone number. Put songs in rotation, then hosts who
talk between songs, ads every few songs and giveaway clips, all played in a
random order. Now and then a station goes 20 Minute Non-Stop, plays a Double
Play by one artist or a Throwback. Radios are live, everybody hears the same
moment, and they are always free.

**Music Players.** A computer with a speaker, signed in once with your Foxy
name and PIN. Now Playing, Library, Radio and Upload on its screen, and a
monitor beside it shows what is on across the room. Without FoxyCloud+, 10
songs from the library a day and 2 uploads; radios never count.

**The Music app.** On every Pocket, by Foxy: the remote for your Music
Players. Play a song, queue one, tune in a radio, pause, skip, volume. Upload
a song from the Pocket's Downloads, dropped on its screen, or from your
FoxyCloud.

**Phone numbers.** Messages and Urgent Contact need a number of your own:
Messages, Phone tab, Get a number. Then call or text any number, a friend's
or not. 40 messages and 10 calls a day, 500 and 100 on Tier 1, unlimited on
Tier 2. Companies get a number in the Company app's Store tab, and a call to
it tells the owner who called.

**Radio giveaways.** When a giveaway clip plays, the station's number is on
Now Playing, on the Music Player's monitor and in the Music app, with a Call
button. A call is 50, and every call is another entry. When the lines close,
one caller wins a random 100 to 500, paid by the Bank. The Music Server can
start one at the next break too.

**FoxyCloud+ Tier 1 and Tier 2.** Tier 1 is 500 every 5 days: 25 MB, 500
messages and 100 calls a day. Tier 2 is 1000: 50 MB and no daily limits.
Both have unlimited songs and uploads, no Foxy Cash fee, early tickets, and
DFPWM on your CCG Casinos. Moving up costs the difference and keeps your
renewal day; moving down happens when it renews.

**CCG Casino music: MIDI or DFPWM.** My Casino, a table, Music switches
between them. MIDI plays songs on the console or from your FoxyCloud. DFPWM
plays a Music Library song on repeat, or a radio live, while you have
FoxyCloud+.

**Casino music from FoxyCloud fixed.** It played only when the CCG Casino
already had a file of the same name. A CCG Server or console from before
Beta 3 ignored the song. Now the console tells My Casino what it can play
and how it is going, and says when the CCG needs updating. The song's
ticket lasts hours, so a restart or an update does not lose it, and a fetch
that fails is tried again.

**App icons.** Every icon has a coloured background and a light frame down
both sides. The tile reads five cells wide, a little narrower than before.
Icon Creator paints a new app's icon in Dev Mode.

**The CCG is two.** CCG Home is Home Mode on its own. CCG Casino is a table
run by a company: Roulette, Blackjack, Heads or Tails and Poker, dealt by
the CCG Server and played from the CCG app's Bet tab. Owners run it from My
Casino: Auto, the next game, or being the dealer. Both are in Easy
Deployment.

**Casinos earn.** A table's rounds go into its company's casino balance. A
big win can be a loan from the Bank that the casino pays back first, and
all of an owner's casinos may owe 10,000 together. CASINO MONEY in My Casino
takes profit out or puts money in.

**FoxyCloud.** The FoxyCloud app on every Pocket: your Foxy Account, and
your files on every device. Write notes, drop files on the screen, keep one
in the Pocket's Downloads, and share any file with a six-letter code.

## 16.5.2

FoxyOS 17 Beta 3. Everything from Beta 2, and FoxyCloud, app icons and
subscriptions every few days. Needs the Bank on 16.3 and Cloud Servers set
up with Easy Deployment. Sign up the Pockets, the CCG Server and the CCG
Casinos.

**FoxyCloud.** A new app on every Pocket, by Foxy, and now the home for your
Foxy Account: your name, your PIN and your plan. Text and MIDI files, 100 KB
of them, on every device you sign in to. A file is downloaded only to open
it, like a website, and let go after. Write notes in it, drop files onto the
Pocket's screen, save one to the Pocket's Downloads, and share any file with
a six-letter code.

**FoxyCloud+.** 500 every 5 days: 500 KB, no Foxy Cash fee (Foxy Pay at a
till never had one), and early tickets for events that offer them. Join and
cancel in FoxyCloud's Plus tab; cancelled, it lasts until the day it would
have renewed.

**Casino music from FoxyCloud.** My Casino, a table, Music, FoxyCloud: a
MIDI file from your FoxyCloud plays on the CCG Casino's speakers. The
console streams it into memory and keeps no copy.

**Icon Creator.** Publishing an app in Dev Mode asks for its icon: paint 8
by 6 pixels in the 16 colours, tapping or dragging, with a preview at real
size. Every app FoxyOS has, built in or shipped, has an icon now -- on the
Home Screen, the dock, the App Browser and as it opens.

**Subscriptions every 1 to 15 days.** In the Company app a subscription is
charged every 1, 2, 5, 10 or 15 days, chosen when the product is made and
changed under How often. The till, the customer screen and the pay code all
say how often.

**FoxyCloud+ first at events.** The Event Kiosk's SALE settings can let
FoxyCloud+ members queue before the presale. Members see it on the event in
Tickets.

## 16.5.1

FoxyOS 17 Beta 2. Everything from Beta 1, and casinos earn for their
company. Needs the Bank on 16.2.

**Casinos earn.** A CCG Casino's rounds are its company's: what players lose
comes in, what they win goes out, into one casino balance per company. My
Casino → **CASINO MONEY** shows it, and takes profit out or puts money in
with your PIN.

**Loans for big wins.** A win bigger than the casino has is a loan from the
Bank. The balance goes below zero, you are told, and what the casino earns
pays it back before there is profit again.

**Table limits.** All of an owner's casinos may owe 10,000 together, worst
case; a bet that could go past it is refused, so a table in debt takes
smaller bets. You cannot bet at your own casino. A table set up in Beta 1
starts earning the next time you open My Casino.

## 16.5.0

FoxyOS 17 Beta, for devices signed up to Beta Updates. Not tested yet: that
is what the beta is for. Sign up the CCG Server, your CCGs and your Pockets;
the Bank stays on 16.1, which already has the CCG Casino's money.

**The CCG is two.** CCG Home and CCG Casino are separate downloads in Easy
Deployment. A CCG that updates asks once which it is to be. CCG Home is Home
Mode, untouched.

**CCG Casino.** Set up on the computer's own screen: sign in with Foxy,
choose one of your companies, name the table. The name is in the monitor's
top left corner, and the monitor is only a display now.

**Four classics.** Roulette (single zero, up to eight bets), Blackjack (3 to
2, double, the dealer stands on 17), Heads or Tails and Poker (Hold'em
against the dealer: raise doubles your stake, ties go to the dealer). The
CCG deals; you stay at the table from game to game.

**My Casino.** A new tab in the CCG app: every CCG Casino your companies
own. Switch Auto, choose the next game, or be the dealer and pace the round
yourself. Let go, and the computer deals again.

**The wheel.** In Auto the games spin for five seconds and slow to a stop on
the next one. Waiting for the dealer they turn slowly until a game is
picked. The code is big now, and every game moves: the roulette ball, the
coin, cards dealt one at a time.

**Sound and music.** Speakers play the games' sounds. Drop .mid files onto
the CCG Casino computer's screen and play them from My Casino; the music
goes quieter while a game is on.
## 16.3.1

FoxyOS 16.3.1, for Cloud Servers. Update them now, before they fill up.

**Room to update.** A Cloud Server keeps a staged copy of its own programs'
worth of room free, and never gives it to FoxyCloud files. Before this, a
full Cloud Server had too little room left to update itself -- even to this
fix. The room it tells the Bank it has leaves that out.

## 16.3.0

FoxyOS 16.3: Cloud Servers, and the Bank behind FoxyCloud, ahead of the
FoxyCloud app in the next FoxyOS 17 beta. Update the Bank (Core and Vault),
then set up Cloud Servers with Easy Deployment.

**Cloud Servers.** A new role in Easy Deployment. Run five or more: each
registers with the Bank once, with the operator code, and FoxyCloud spreads
everybody's files across all of them, piece by piece, to whichever has the
most room. The Bank keeps the directory on its Vault and never stores a byte
of a file. `cloud_copies = 2` keeps every piece on two servers instead.

**FoxyCloud storage.** Every Foxy Account has 100 KB. A file goes onto the
Cloud Servers, and comes back, only with a ticket from the Bank that names
each piece and how big it may be. A share code opens one file, read-only,
for whoever has it.

**FoxyCloud+.** 500 every 5 days: 500 KB of storage, no Foxy Cash fee, and
early tickets for events that offer them. It is listed with your other
subscriptions. Cancelled or unpaid, it runs to the end of what was paid for
and stops; your files are kept, and nothing new fits until they are under
100 KB.

**Subscriptions every 1, 2, 5, 10 or 15 days.** A till product or an app
subscription can be charged every few days, not only daily, and the Pocket
says how often. Existing subscriptions stay daily.

**FoxyCloud+ pre-presale.** An event can let FoxyCloud+ members into its
queue before the presale. They stay in for the presale too.

## 16.2.0

FoxyOS 16.2, for the Bank: casino money for the CCG Casino of FoxyOS 17.
Nothing changes on any screen yet. Update the Bank (Core and Vault).

**Casinos earn for their company.** A CCG Casino table is linked to its
company, and the company has a casino balance for all its tables: what
players lose comes in, what they win goes out. The owner takes profit out,
or puts money in, with their PIN.

**Loans for big wins.** A win bigger than the casino's balance is a loan
from the Bank: the balance goes below zero, the owner is told, and what the
casino earns pays it back before there is profit again.

**Credit limit.** An owner's casinos together may owe at most
`ccg_casino_credit` (10,000), counting every round in play as if it ended as
badly as it could; a bet that could go past it is refused, so a table in
debt takes smaller bets. Owners cannot bet at their own casino.

## 16.1.0

FoxyOS 16.1, for the Bank: the money side of the CCG Casino that FoxyOS 17
brings. Nothing changes on any screen. Update the Bank (Core and Vault).

**Casino bets.** Roulette, Blackjack and Poker join Heads or Tails at the
Bank. A casino stake is up to eight bets, each of a kind the game has --
a number, red or black, a dozen; a hand -- and the CCG Server says only how
each one ended. What that pays is the Bank's own table, so a server can
call a bet the wrong way but cannot name a price. A tie gives the stake
straight back; winnings are held for a day, like every CCG win.

**Whose a casino is.** A CCG Casino belongs to a company. The CCG Server
asks the Bank which companies somebody owns, with their own session, before
it lets them set one up or control it.

## 16.0.0

FoxyOS 16: the two betas, finished. Update the Bank (Core and Vault), the
App Server and the CCG Server. The App Server ships Yap!, which every
Pocket fetches once, and Bet's lobbies need the new CCG Server.

**Interactive Notifications.** A call is a banner at the top of the screen
with Accept and Decline, and the Pocket keeps working under it. A
verification code is one too, with Paste.

**Messages.** An app of its own: bubbles in your theme colour, syncing
twice a second in a chat, Chats and Groups tabs. Money requests are bubbles
with Pay and No, and the money button slides a keypad up over the chat.

**Yap!** Yap and Yap Chat are one app, by Foxy, on every Pocket: Feed, a
PIN-locked Chat whose messages go a day after they are read, and Yap Map.
Taken off, it stays off.

**Yap Map.** Your friends' coordinates while they are in a Coordinate Zone,
where the GPS Anchors can place their Pocket. Only friends who use Yap!;
Hide me takes you off.

**VerCode.** Apps send verification codes, from their publisher, into
Messages and as a notification with Paste. Signing up to Yap! uses one.

**Bet lobbies stay open.** On a CCG and in the CCG app, a lobby lasts from
game to game under the same code. After a round the players stay in it,
see how it went and wager again for the next, which the CCG can switch to
another game; a CCG keeps its code for its next lobby too. Whoever has
wagered when a round starts plays, and anybody still choosing sits that
round out instead of holding it up.

## 15.5.1

FoxyOS 16 Beta 2, for devices signed up to Beta Updates. Not tested yet:
that is what the beta is for. Everything from Beta 1 is still here.

**Calls work.** A call coming in stopped the Pocket in Beta 1: the banner
code used a part of the screen library before it existed. Fixed.

**Yap!** Yap and Yap Chat are one app, by Foxy, and every Pocket gets it
with the update. Feed for posts, likes and replies; Chat for private
messages behind your PIN, gone a day after they are read; and Yap Map.
Take it off and it stays off. Yap Boost did not come along.

**Yap Map.** Not a map: your friends' coordinates while they are in a
Coordinate Zone, somewhere the GPS Anchors can place their Pocket. Only
friends who use Yap!, and Hide me takes you off everybody's.

**VerCode.** Apps can send you a verification code. It arrives in Messages
from the app's publisher, the company behind it, and as a notification with
Paste, which fills in the box the app is asking in. Signing up to Yap! uses
one.

**Group Chats.** Messages has Chats and Groups tabs. Friends lost its Chats
tab: Friends is for friends, Messages for messages.

## 15.5.0

FoxyOS 16 Beta, for devices signed up to Beta Updates. Not tested yet: that
is what the beta is for.

**Calls are banners.** An incoming call is a banner at the top of the
screen, in the look of the new notices, with Accept and Decline in it. The
Pocket keeps working under it: whatever is open stays open and usable.

**Messages.** An app of its own on the Home Screen, with chats as bubbles:
yours on the right in your theme colour, theirs on the left.

**Money in the chat.** A request for money is a bubble, with Pay and No on
it for everybody else, and a payment is a bubble too. No separate menu.

**A money tab.** The money button slides a keypad up from the bottom of
the chat to request or send, over the chat rather than a new screen.

**Faster chats.** An open chat syncs twice a second, and a request paid or
turned down shows as it is now.
## 15.2.0

FoxyOS 15.2, a quick fix: Prioritize Updates, and the Bank getting ready
for FoxyOS 16.

**Prioritize Updates.** A release that does not fit beside a Pocket's apps
no longer waits for you to clear space. The Pocket takes apps off to make
room, biggest first and Foxy last, keeping what each one saved, and puts
them back once the release is in, as soon as there is room. On unless you
turn it off in Settings, Updates.

**Ready for FoxyOS 16.** The Bank can send VerCodes for apps, from their
publisher, and answer Yap Map. Nothing uses either until FoxyOS 16.

## 15.1.0

FoxyOS 15.1: Beta Updates on every device, ahead of FoxyOS 16 Beta.

**Beta Updates everywhere.** Every server, kiosk, terminal and console can
sign up to Beta Updates now, not only the Pocket: BETA UPDATES on a
server's Server tab, BETA on the Event Kiosk, Beta Updates on the Delivery
Terminal's Setup, the Border Controller's Owner tab, the Admin Terminal's
System tab and the CCG's Home Mode settings. Signed up, a device installs
each beta by itself as it comes out, after checking for the release.

**The Bank too, with its Vault.** A Bank signed up takes betas, and its
Vault follows it over the cable as it always does, sent the same beta.
Its screen warns first: every Pocket uses the Bank.

**Leaving keeps the beta.** A device that leaves keeps the beta it has until
the full release, which is newer, arrives the usual way. A Bank on a beta
is never mistaken for a release to follow.

## 15.0.0

FoxyOS 15. Stores move onto the web, notices become banners, Foxy opens
straight away and the App Browser gets a front page. First out as FoxyOS
15 Beta (14.5) to Pockets signed up to Beta Updates.

**Shop Websites.** Shop Apps are websites now. A store's address is
name.shop, set on its Store page in the Company app. Type it into
Internet and the store opens as itself, on its own front door with the
address on top. The Shop code is held in memory for the visit, so it
costs a Pocket nothing, where a Shop App was 27 KB. A Shop App still on a
Pocket comes off it at sign-in, its store's address saved in Internet.

**Notices are banners.** A notice is a banner across the middle of the
screen, over what was there, opening from a line drawn out from the
centre: green when something went right, red when it did not.

**Foxy opens straight away.** No intro, and no opening animation. The
Foxy Bank card drops in from the top and is done in two seconds, once
each time Foxy is opened: not again after visiting another tab.

**A new App Browser.** The front page has the newest apps and this
week's most downloaded, in two carousels that turn by themselves, with
arrows to turn them by hand. Explore lists every app, A to Z, with search.

**Beta apps.** A Pocket on a beta gets the beta's own copies of the apps
FoxyOS ships, and the App Server leaves them alone until it is on a
release again.

## 14.1.0

FoxyOS 14.1, a quick one: Beta Updates, and the Bank and App Server getting
ready for FoxyOS 15.

**Beta Updates.** A new tab in the Pocket's Settings. Sign up and the
Pocket gets the next FoxyOS before everybody else, before it has been
tested. The tab shows the newest beta and gets it; leave any time.

**Betas are numbered .5.** FoxyOS 15 Beta is 14.5. A Pocket reads a minor
version of 5 as a beta wherever it finds one and only installs it if it
signed up, and it always asks first, even when updates are automatic. A
beta is published in a manifest of its own, so the Bank, every server and
every Pocket that did not sign up never see it. Leaving keeps the beta you
have until the full release, which is newer, arrives the usual way.

**Ready for FoxyOS 15.** The Bank keeps stores' .shop addresses and the App
Server counts downloads per day. Nothing uses either until FoxyOS 15, and
nothing changes for anybody on 14.

## 14.0.0

FoxyOS 14, all about the Pocket. A new start-up and update animation, a
Till mode you can find, INVT by Foxy, and Shop Apps.

**Circles at start-up.** Your theme colour opens from the middle of the
screen, then black opens over it, three times. POCKET lands on black, then
"Powered by FoxyOS" and the version.

**Circles while updating.** A Pocket downloads under the same circles and
asks under POCKET. Installing plays them for fifteen seconds. Easy
Deployment plays them when it installs the Pocket.

**Till mode.** It has its own tab on the Company app's front page, an App
Action, and a place under Sell's More. The till fills the screen, the Pocket
never locks while it is open, and leaving asks for your PIN.

**INVT, by Foxy.** A new app for invitations and small events: one price,
a number of spots, no queue. Sign in with Foxy. Public events are in
everybody's feed; private ones only reach the people you invite.

**A ticket to fill in.** A new INVT event is a ticket rising from the
bottom: title, when, about, spots, price, public or private.

**Invite friends or anybody.** Pick from your friends, or type a FoxMail
address; they are mailed from your own address and told on their Pocket.

**Up to ten tickets.** Join free events with a tap, pay for others with
your PIN, the money straight to the host. Your tickets drag down from the
ticket at the top of the feed.

**Hosting.** See who is coming, check people in by their ticket code, or
cancel with everybody refunded, checked before any money moves.

**Shop Apps.** On a store's page in the Company app, Make a Shop App gives
the store an app of its own in the App Browser, opening on its own front
door.

## 13.0.0

FoxyOS 13. The Service Kiosk merged into the Company app as its till, tickets
go on sale the real way with a queue and presales, and every app opens with a
motion of its own.

**The till is in the Company app.** Company has a Sell tab, first of four:
products as tiles, a bag, Charge with Foxy Pay or a pay code, Find for the
customer first, a custom amount, and the MyID Verifier. Point of Sale in
search opens it straight away.

**Made for standing computers.** Install the Pocket on an Advanced Computer
and the till spreads out into a receipt and a wall of products. Every colour
monitor attached is a customer screen: the welcome, the order, the code, the
thank you. A tap on one never presses the till's buttons.

**The Service Kiosk has merged.** An updated kiosk says so and offers
Download Pocket, which turns the computer into a Pocket. A kiosk never
linked to a company offers to pay out what it still holds first. Easy
Deployment no longer lists it.

**Dev Mode is in Settings.** Apps and games are published from the Pocket
now, under your own Foxy Account, from /apps.

**Your own bill, never.** Foxy Pay at a till skips the company's owner, whose
Pocket is usually the nearest of all.

**Tickets on sale at a set time.** An event can open its sale at a day and
time, with a countdown until then. Events made before 13 are on sale now.

**The waiting room and the queue.** Everybody waiting when a sale opens gets
a random place; later arrivals join at the back. A few people choose at a
time, two minutes each, counted down on screen. Keep the screen open.

**A limit per person.** One to ten tickets, set by the organizer, across
every purchase.

**Presales by invite.** At the Event Kiosk, an organizer sets a presale and
invites people by FoxMail address or name. The invite is mailed from the
organizer's own address, and only the person invited gets in.

**Every app opens its own way.** A motion in the app's colour grows from
the icon that was tapped: Friends ripples, Tickets tears, MyID scans, CCG
boots like an arcade. Every other app gets a shape of its own.

**Room for the till.** The apps the App Server ships now download without
their comments, a third smaller, so a Pocket with every app still has room
to update.

## 12.1.0

FoxyOS 12. Every device runs FoxyOS and the phone is the Pocket; MyID is
the government's app and holds the new Digital ID; and every device
updates under the new FoxyOS update screen.

**FoxyOS 12.** Every device names FoxyOS 12 on its boot screen -- the
Pocket, kiosks, terminals, consoles and servers. Protocols, file names and
saved data keep their old names, so nothing needs reinstalling.

**The Pocket.** The phone is the Pocket everywhere a person reads it: its
start-up, its header, Settings, the guide and Easy Deployment.

**MyID.** One app for the government: ID, Visas, Tax and Countries. Tax
and Customs are gone from the Home Screen; favourites and QuickActions
that opened them open MyID. Foxy's tax demand row points to MyID.

**The Digital ID.** Get one in MyID with your name and PIN. It counts once
the government confirms it at an Admin Terminal (People, DIGITAL IDS).
Show your MyID Code to prove who you are.

**Visas need a Digital ID.** The Bank refuses a visa application from an
account without a confirmed one.

**The MyID Verifier.** On every Service Kiosk (Kiosk tab) and at the Event
Kiosk's door: type the code somebody says, and it answers VALID and their
name, or NOT VALID and why. Five unknown codes, and it waits a minute.

**The FoxyOS update screen.** FOXY blinks in the middle while a release
downloads, over a thin bar along the bottom edge. Easy Deployment
downloads under it too.

**Install, or Cancel & Delete.** The Pocket downloads a release first,
then the screen slides up into the question: the version, what it is,
and two buttons. Cancel & Delete throws the download away. This release
still arrives under the old screen; the next one uses the new.

**Countries.** The Pocket, the Border Controller and the Bank's messages
say country where they said territory.

**Room to update.** The Pocket's program now downloads without its
comments, a third smaller, so a phone with every app installed has room
to stage the next release beside them.

## 12.0.0

12.0 Final. The CCG console always starts and gets games from the App
Server, every program has only the tabs it needs, apps update themselves,
pickup points get a Me tab and discounts, and a new world starts with Foxy.

**The CCG console always starts.** It opens on a menu -- HOME MODE and BET
PLAY -- with what it found on the network. Home Mode needs no server; Bet
Play signs in when opened and says exactly what is missing. A new console
asks for its colour and Home PIN first. A console still showing "CCG COULD
NOT START" is on a release from before 12.0: let it update.

**The Game Browser.** In Home Mode, the CCG app's Game Browser lists the App
Server's games; the console fetches one, checks it, and keeps it beside the
four. Games run in a box: no disk, no network, no monitor. The App Server
ships Brick Breaker.

**App or game.** Dev Mode asks the first time a file goes out: an app goes
to the PUMPE's App Browser, a game to the CCG's Game Browser.

**Only the tabs each program needs.** No More anywhere. FoxMail shows all
four; Company is Items, Store, Deals (pickup points open from Store);
Settings puts Close PUMPE on Account; kiosks and terminals got a Kiosk,
Setup or System tab for what More held; servers are Status, Activity,
Server.

**Apps update themselves.** From the Home Screen, every ten minutes, the
PUMPE fetches new versions of its apps, keeping what each one saved. A
failed download leaves the app as it was.

**Pickup points: Collect, Store and Me.** The counter has tabs. Me: type
your name, say yes on your PUMPE, and see your orders for that point --
take what has arrived, get ready for what is coming.

**Discounts at the pickup counter.** The Store shows the company's sale
and takes discount codes, priced by the Bank exactly as the Shop app is.

**Welcome to Foxy.** On a new computer in a world with no Bank, Easy
Deployment opens on Welcome to Foxy and fetches the Bank Server from GitHub.

**A shorter guide.** Three steps, no Skip, ending on Welcome to Foxy.

**Internet suggests as you type.** The address box offers the sites you
saved and visited.

**Foxy's bank list is denser.** One line per action, so most of it fits
without scrolling.

**Kiosk mail's Next address works.** It was behind a More that never
answered; it is on the bar now.

## 11.9.1

12.0 Part 1. A new look in every program, Home Mode on the CCG, discounts in
the Shop, and the Vault update over the cable made visible and sturdier.

**A new look everywhere.** Tabs float in a pill above the bottom of the
screen, clear of both sides and of the bottom row. Every program puts its
three main parts there, and the fourth is More: every other page, with a
search box and suggestions as you type. The PUMPE, every app, every kiosk and
terminal, and every server -- the Bank and Vault included.

**Pick a main colour.** Every device starts orange, like the fox. Pick
another when it is set up, or later in its settings (on a server, in More).
The Bank Server and Vault keep the Bank's colours.

**The PUMPE opens on its lock screen.** A big clock and the account's name;
the PIN unlocks the account the phone belongs to, and there is no sign-in
screen to reach from there. Remove account in Settings is how a phone
changes hands.

**CCG Home Mode.** Four games made for one player -- Snake, Meteors, Simon
and 2048 -- free, with no lobby, no wager and no CCG Server. Press HOME MODE
on the console, enter its PIN, and type the code it shows into the CCG app:
your PUMPE is the controller. Best scores are kept on the console.

**Consoles ask for a Home Mode PIN.** A console asks its owner for a PIN on
its first start after this update, never over an arena in Auto Mode. A
console that cannot reach the CCG Server still offers Home Mode.

**The Bet app is the CCG app.** Home, Bet and Scores tabs. Bet Play is as it
was. Your dock and QuickActions that opened Bet open CCG.

**Discounts in the Shop.** A store can put everything on sale, make home
delivery free (always, or above an amount), and hand out codes: a percentage
or an amount off, free delivery, a limited number of uses. Set it all up on
the Company app's new Discounts page, behind More.

**Discount codes at checkout.** The Shop app shows what a basket comes to
before you pay -- the sale, a code, delivery or free delivery -- and has a box
for a code. The Bank works out every price. An order a code makes free moves
no money and can still be cancelled. The order page says what you saved.

**UPDATE VAULT, next to RE-PAIR.** While the Vault runs an older release than
the Bank, the Bank's Server tab shows UPDATE VAULT. It sends the release over
the cable step by step on screen, and says why if it does not go.

**Vaults make room for their updates.** A Vault was a Bank Server first and
kept that Bank's old download cache and program. It clears them now, and a
full disk is refused with how much it needs. A dropped piece is sent again,
and a slow install is waited for. On a Vault from before this release that
says its disk is full: hold Ctrl+T on it, type delete /updates, then reboot.

**Kiosks and terminals on tabs.** Service Kiosk: Sell, Products, Store.
Delivery Terminal: Open, Done, Pickup. Event Kiosk: Home, Events, Door.
Border Controller: Gate, Scan, Owner. Admin Terminal: Tax, People, Inbox.

**Servers on tabs.** Status, Activity and Server on every server, with More.

**Fixed: territory owners never heard about visa requests.** The Vault
looked up the owner under a name that was never set, so the notification
was never sent.

**Fixed: opening a Revolution account stopped the app.** It now offers to
bring money over, as it was meant to.

**Fixed: smaller things.** Foxy opened on a tab from search no longer
closes on the first tap. The Internet app keeps the sites you visited and
saved. Cancelling FIND ACCOUNT on the Admin Terminal goes back instead of
listing everyone.

## 11.9.0

12.0 Pre. Easy Deployment, rebuilt from nothing as a downloader.

**Easy Deployment is a downloader now.** Everything it installs comes
straight from the published release on GitHub, each file checked against
the release manifest. It no longer asks a Bank Server for anything -- which
is what went wrong in 11.2: a Bank handed every device its copy of Easy
Deployment, and a Bank whose own program sat in that copy's place turned
every device it set up into a Bank, whatever you picked.

**The PUMPE has the first screen.** One big button installs it. Press the
down arrow, or just start typing, to search every other program. Results
change as you type, and search reads keywords too: "shop" finds the Service
Kiosk, "casino" the CCG console, "web" the Internet Server. Enter or a tap
opens that program's own screen, with the same big install button.

**A computer boots whatever is beside its installer.** On the way up it
installs a newer release if there is one, then starts the program that sits
next to its copy of Easy Deployment -- in /pumpe, or wherever a Bank built by
hand keeps its files -- and never rewrites /startup.lua. A Bank in any layout
updates into this release and starts again.

**Settings stay when you reinstall.** A reinstall keeps the computer's own
config.lua settings. No program but the Bank Server ever gets the government
key.

**The Bank only hands out Easy Deployment itself.** For devices that still
ask it -- only those with HTTP switched off -- a Bank now recognises its copy of
the installer by its first line, fetches the published one when it has none,
and never overwrites a file in that place that is not Easy Deployment.

Easy Deployment needs ComputerCraft's HTTP switched on, as the Bank already
does. The Foxy Bank Server and the Admin Terminal still ask for the
operator's code.

## 11.2.0

A new Bank Server. The Core ran out of disk and would not start; this is
the Core rebuilt for a Bank that has a Vault, a fraction of the size on
disk, and with nothing left in it that grows for ever.

**History and notifications live on the Vault.** The Core used to keep
every transaction -- three thousand of them -- and fifty notifications per
account in the file that holds the money, and between them they filled its
disk. They stream to the Vault now, which keeps each account's newest thirty
transactions and twenty notifications in a small file of its own. The Core
keeps balances, an unread count for the phone, and a day-by-day income tally
for tax.

**Nothing is lost while the Vault is away.** Records wait in an outbox the
Core saves with the money and go down the cable when the Vault answers. Foxy
and the phone still show them in the meantime, and the dashboard says how
many are waiting.

**Easy Deployment no longer fills the disk.** The Bank used to keep a copy of
every role program it had ever handed out in `/updates` -- the PUMPE's alone
is a quarter of a computer. They are kept in memory now, and the first start
of 11.2 deletes `/updates`.

**A third smaller to download.** The Core, the Vault and the shared libraries
are published without their comments and indentation: the Core is 183 KiB
instead of 271 KiB. The readable source is unchanged in the repository, every
line stays where it was so errors still point at the right line, and a test
proves each one compiles to exactly the same program.

**A Bank never refuses to start over history.** If a save does not fit, the
history still waiting for the Vault is given up -- never money -- and the
Bank carries on.

**A rescue for a full disk.** `tools/bank_rescue.lua`, run on the Bank with
`wget run`, frees what can be fetched again and, only if that is not enough,
trims old history. See the README.

- On the first start of 11.2 the Core moves each account's newest thirty
  transactions and twenty notifications to the Vault and lets go of the
  rest. Balances, pots, subscriptions and everything else that is money stay
  exactly as they were.
- Tax still counts income in a period. The tally reaches back 120 in-game
  days.
- Removed: the 9.2 to 9.3 handover of Vault records, the refund of CCG
  lobbies from before 9.1, and the kiosk aliases kept for 5.3. A Bank still
  on 9.2 or older should update to 11.1 first.
- The Bank also fetches any file its role is missing while it is up to date,
  like every other unattended device since 11.1.

## 11.1.0

Pickup points get an upgrade, and companies get an app.

**Couriers stock parcels with a delivery code.** Every parcel for a pickup
point has a courier's code of its own. The courier types it at the counter,
the same box a buyer types theirs into, and puts the parcel in. No staff
PIN, and the code opens nothing else.

**Foxy Security.** Typing a buyer's code at a pickup point no longer opens
anything by itself. The buyer's PUMPE asks "is this you?" over whatever is
open, and they answer with their PIN. Say not me and the parcel stays in,
and the code changes.

**Pre-confirm from Foxy.** Foxy has a Security tab: questions waiting, and
every parcel at a pickup point. Confirm one ahead of time and its code opens
it without asking, for half an hour.

**The Company app.** Start companies, see them, and run them from the phone:
products, prices, favourites, the online store and its terms. Everything a
Service Kiosk does to manage a company, in the App Browser, from PUMPE.

**Delivery Mode.** A Delivery Terminal cut down to the road, in the Company
app. What is out for delivery, with the courier's code for a pickup point or
the coordinates of a home, how far and which way. Mark home deliveries done
from there.

**Buy now at pickup points.** A pickup point can sell on the spot: STORE at
the counter lists what is in its lockers, the customer pays with Foxy Pay or
a code from another bank, and it comes out into the pickup chest. What it
sells, and for how much, is set up per point in the Company app.

**Apps missing from the App Browser, fixed.** An App Server only offers what
is on its own disk, and it only ever downloaded the files its old updater
knew about -- so every app added since it was set up, FoxMail included, was
never there. Up-to-date servers and terminals now check they have every file
their role needs, and fetch just the missing ones.

- A pickup point on 11.0 cannot wait for Foxy Security, so it is told to
  update rather than hand parcels over unchecked: staff leave Pickup mode
  once and it updates. From 11.1 on, a pickup point updates itself after a
  minute with nobody at the counter.
- Staff no longer stock parcels; STAFF has RESTOCK STORE instead, which files
  whatever is in the pickup chest into lockers as stock. Parcels already on
  their way when 11.1 lands get a courier's code.
- The question waits two minutes; a pre-confirmation lasts thirty. These are
  real minutes, not in-game ones -- somebody is standing at a counter.
- Store stock is whatever is in the lockers that is not somebody's parcel. If
  a sale comes up short -- a locker emptied by hand while the customer paid
  -- the customer is told and the owner is notified who is owed what. The
  refund is the owner's to make: a sale paid from another bank cannot be
  reached from here.
- Only the Company app (or the phone itself) can run a company, and only
  Foxy can answer Foxy Security: every other app on a phone uses the same
  session, and none of them has any business doing either.
- Linking a kiosk, taking cash out of one and Dev Mode stay on the kiosk:
  they are about that machine, not the company.

## 11.0.0

A big one. Shop learns to give money back, the PUMPE gets email, every app
is laid out the same way, search moves out of the dock, and a Bank Vault
keeps itself up to date through its Core.

**Returns in Shop.** Every order can be sent back for at least five days
after it arrives -- stores can offer longer, up to thirty. The buyer asks
from the order's page; the store refunds it from a Delivery Terminal once it
has the goods back, or declines with a reason the buyer is told.

**Cancel before an order is confirmed.** An order confirms two hours after
checkout. A store can let buyers cancel until then, and while it can be
cancelled the Bank holds the money rather than the store, so a cancellation
is always refunded in full.

**Stores can refund too.** Cancel and refund any open order from the
Delivery Terminal -- sold out, say. Refunds go back to whichever bank paid,
and are retried until that bank answers.

**FoxMail, on every PUMPE.** Email. Everybody can have an address at
foxy.com, and anybody with one can write to anybody else. It installs itself
at sign-in, like Foxy.

**Company email.** A company registers a domain of its own --
revolution.com -- with up to five addresses. Its owner reads them in FoxMail
beside their own address, and its Service Kiosks read and write them too.

**The Email API.** An app can send email from its company's address with
api.mail.send -- a receipt, a reminder. Only its publisher's company's
address, and fifty a day.

**Tabs along the bottom, in every app.** The way Shop did it first: an app's
parts in a row at the bottom. Friends, Tickets and Customs lose their hub
pages and open straight onto their first tab.

**The new Foxy.** Bank and Account, as tabs. It opens on the bank.

**A way home from every app.** Tap the mark at the top left. Shop 10.2 had
no way out but Ctrl+T, which was a mistake.

**Search has a bar of its own.** A slim one, just above the dock, so all four
dock slots are yours again and the app grid keeps every row.

**Suggestions as you type.** Type "fox" and Foxy, Foxy Cash and FoxMail are
already under the field. Tap one to go straight there.

**Keyboards that can type an address.** The on-screen keyboard had no @, no
full stop and no comma. FoxMail's has.

**Bank Vaults update over the cable.** When the Core runs a newer release
than its Vault, it sends the Vault that release down the pair cable, and the
Vault installs it and restarts. A paired Vault no longer fetches its own, so
the two halves always run the same release.

- Two hours and five days are in-game time, like every clock in the Shop: a
  Minecraft day is twenty real minutes, so an order can be cancelled for
  about a minute and forty seconds of real time, and returned for about an
  hour and forty minutes. Both are in config.lua (`shop_confirm_hours`,
  `shop_min_return_days`) if your server wants them longer.
- A return refunds the whole order, delivery included. Nothing checks that
  the goods came back but the store: that is why it is the store that
  presses REFUND, and why the buyer is told when it declines.
- Terms are fixed when somebody pays: a store turning cancellations off, or
  shortening its window, changes new orders only.
- A refund owed to another bank that refuses it -- a closed account -- lands
  in the buyer's Foxy account instead.
- FoxMail keeps thirty messages per inbox and fifteen sent, 300 letters a
  message, five recipients, forty sent a day per address. Mail lives on the
  Vault in a file of its own.
- Revolution is Take, Pay and Account; BuckApp is Money and Account; Website
  Crafter is Sites and New. Apps with one screen -- Internet, Tax, Subs,
  Reminders, QuickActions, Settings -- keep their Home button rather than
  growing tabs they have nothing to put in.
- The Vault only takes a release from its own Core, only a newer one, only
  the files a Vault installs, each checked against what the Core announced.
  config.lua is merged with the Vault's own settings, and every file goes in
  or none do. The first move to 11.0 happens the old way; after that, the
  cable.

## 10.2.0

Called **10.2 Shop**. Buying something used to mean walking to the store and
standing at its kiosk. Now the store is on your phone, and what you buy comes
to you -- to your door, or to a pickup point that hands it over by itself.

**Shop, a new app.** Every store that has opened online, each in its own
colours. Fill a basket and it goes to your door or to one of the store's
pickup points. Get it from the App Browser.

**Any company can open a store from its Service Kiosk.** Settings, then
Online Store: a colour, a tagline, which products are online, home delivery
(with a fee or free) and pickup, then Open. Subscriptions stay at the till --
they are not something anybody delivers.

**Checkout is where, then how, then your PIN.** Where is a place you kept,
where you are standing (GPS), coordinates you type, or a pickup point. How is
Foxy, or any other bank by its Account ID and that bank's own PIN. The price
comes from the store's list at the Bank, never from the phone.

**Places stay on your phone.** Home, the farm, the shop: kept in the Shop app
and nowhere else, so the next checkout is one tap. The Bank sees an address
once, on the order it belongs to.

**The Delivery page is live.** It asks again every few seconds while it is
open, and every step the store takes arrives as a notification too -- packing,
out for delivery, delivered, with whatever the driver had to say.

**The Delivery Terminal, a new role.** A company's warehouse board: every
order, moved through premade stages or the company's own words ("Stuck in the
rain"), and DONE when it arrives. On an Advanced Computer in the warehouse,
or a Pocket Computer in a driver's hand.

**Pickup points hand out parcels by themselves.** A Delivery Terminal wired
to a row of chests becomes one with its PICKUP button: one chest customers can
open, the rest walled off as lockers. Staff put a parcel in the pickup chest
and the terminal files it in an empty locker. The buyer types the code from
their phone and the terminal moves it back out, and can pulse redstone for a
door, a lamp or a bell.

**Pickup mode keeps customers out of the shell.** Whoever is at a pickup
point's keyboard is a customer, and the shell could empty every locker. So
Ctrl+T does nothing in Pickup mode, a reboot comes straight back to the
counter before anything else runs, and leaving takes the staff PIN. The
company's owner can always sign in instead.

**Paying from another bank.** Foxy asks the buyer's own bank to charge the
account, with that bank's PIN, which goes to that bank and nowhere else. A
charge nobody answered is never guessed at: if it turns out it landed, it is
refunded by itself. Another bank can only pay whole amounts.

**Web pages can keep things.** `api.data` stores records for a page -- a
guestbook, a high-score table -- filed under its own domain, so one site can
never read or write another's.

**A web page can no longer ask for your balance.** 10.1 let a page ask
FoxyLogin for any scope an app could, balance and friends included. A page
gets your name now, and nothing else, whatever it asks for.

- A pickup point moves items with ComputerCraft's `pushItems`, which only
  works between inventories on the same wired network: a wired modem on every
  chest, the pickup chest included, and networking cable back to the
  computer. Chests touching the computer work too, but not a mix of both.
- Anything left in the pickup chest when a customer arrives is moved into a
  spare locker first, so nobody walks off with a stranger's things.
- Six-digit codes, five wrong ones a minute per pickup point. Five wrong
  staff PINs lock the staff door for five minutes, and the count survives a
  reboot.
- The Delivery Terminal never updates while it is in Pickup mode; it waits
  until staff take it back to the board.
- The code for a pickup order is only ever shown to the buyer. Staff deliver
  parcels without needing to know it.
- A store's owner cannot order from their own store, and a store with nothing
  online, or no way to deliver, cannot open.

## 10.1.0

**A website is a program now.** Titles and lines of text got you one kind of
page and no other; this gets you whatever you can write. Website Crafter is a
code editor, the Internet app runs what it downloads, and the difference
between a website and an app is the one that matters:

**An app lives on your phone. A page is a visit.** A website is fetched when
you open it, written down, run, and deleted -- whether it returned, errored
or you closed it. Anything a previous visit left behind is swept at start-up,
so a page that took the phone down with it is not still on it afterwards.

**What a page cannot reach is the feature.** It is code a stranger wrote that
you never chose to install, so it runs in a box with no filesystem, no
rednet, no http, no shell and no peripheral -- absent rather than restricted.
No `load`, so it cannot fetch more code and grow. Not the whole ui library
either: `ui.pin` returns the owner's PIN in the clear, and handing that to a
page off the internet is not a question worth asking twice. And nothing of
the Bank.

**Except Foxy Signin.** A page can know who you are, once you say so, with
the same sheet and the same remembered answer an app gets. The grant is filed
under the domain, so signing into one site says nothing about any other. A
page can know who you are; it can never know what you have.

- **The phone opens websites, not the Internet app.** An app has no
  filesystem and no `load`, and giving one either so it could browse would
  hand every app on the phone the means to run whatever it downloads. The
  Internet app is an address bar and a short history.
- **Website Crafter ships templates**, including a working Foxy page as the
  worked example: signing in, drawing, and a button that does something.
  Nobody writes a site from an empty screen on a 26 column editor, and they
  are not meant to.
- **The Internet Server compiles a website before it will store it.** It is
  the only machine in the chain that can -- a PUMPE app has no `load` -- so a
  page that does not parse fails for its author rather than for every reader.
  Website Crafter's Check button asks the same question before publishing.
- **The list of every website is gone.** It was a phone book nobody asked
  for, and a front page belonging to whoever published first. You type a
  domain, the way you would say one out loud.
- A website published before 10.1 says so when it is opened, and its owner
  has to publish it again. Being told that is better than opening an empty
  screen.

## 10.0.1

Called **10.0 Simple**. Ten built-in apps, nine screens in Settings and a
catalogue that keeps growing -- and the way to reach any of it was to know
which page it was on. One idea fixes all of that.

**Everything this phone can do is a labelled action.** Opening an app is one.
So is Foxy Cash, so is Network, so is My Tickets. An app declares its own in
its first lines:

    -- PUMPE APP ACTION: cash | Foxy Cash | Send money to a friend

Read off the file rather than asked for at runtime, because search has to
know what an app does without running it. Open one and the app goes straight
there and closes when it is done -- nobody who searched for Foxy Cash wanted
two taps of Foxy's front door first.

**Search lives in the dock**, on every page, next to three favourites instead
of four. It finds apps, app actions and every setting. What it does not find
is one tap from the results: the App Browser, with the same words already
typed in.

- **Settings has a search bar**, over one list that search, Settings itself
  and a QuickAction all read. Nine screens behind two page turns is nine
  screens you have to already know the position of.
- **So does the App Browser.**
- **The Home Screen holds twelve apps instead of nine.** Icons sit three rows
  apart rather than four. Two apps arrived this release and the answer to "a
  bunch of pages" could not be another page.

**QuickActions** is a few app actions in a row. Add steps, add a Repeat to
multiply the step above it, then either run it yourself or have it run every
day at an hour you pick. A QuickAction can sit on the Home Screen as an icon
that *does* something rather than opening something.

**Reminders** tell you something later, as a banner that drops in and goes or
as a full screen alert that waits for you. Say it in hours rather than
picking a date: two numbers on a pocket screen to mean "in three hours" is
one number too many.

Both are kept on the phone and fired by the Home Screen's own tick, which is
a real limit worth saying plainly: a PUMPE that is switched off, or sitting
on its lock screen, is not reminding anybody. It catches up the moment the
Home Screen is open again.

## 10.0.0

**The Web Update.** Apps are hard to write. A website is not, and now there
is somewhere to put one.

**Website Crafter** is a PUMPE app for writing a website on a pocket screen:
titles and lines of text, a main page and up to two more. Pick a name, write
something, publish. Two websites per account, which is a limit that will
move once there is something to learn from.

- **Your name is reserved at the Bank.** The letters land one at a time,
  then the screen says *You're in, [your name]* and hands you a card with the
  domain on it. That is the Vault's register, not this phone's: a name means
  the same thing to everybody on the network, and it is still yours if
  somebody rebuilds the machine serving it.
- **The website itself is saved on the phone.** So Website Crafter works with
  no Internet Server anywhere on the network -- you can write the whole thing
  and publish it the day somebody sets one up.
- **A new site takes two in-game hours to open.** Go to it before then and it
  says *We're still preparing. Come back soon.* -- which is true, and reads
  better than a site that appears to be broken.
- **Editing costs half an in-game hour of downtime.** Long enough to notice,
  short enough to forgive, and it is what stops a page changing under
  somebody mid-sentence.
- You can rename a domain or delete a website whenever you like, live or not.

**The Internet app** reads the web: type a domain, or pick one off the list
of what is out there. Sub pages are tabs along the bottom.

**The Internet Server and Terminal** is the machine that holds everybody's
pages. It is deliberately not trusted with anything else -- it never sees an
account and never checks a PIN. Publishing works like handing over a ticket:
the PUMPE fetches a one-shot ticket from the Bank for a domain it owns, the
Internet Server takes that ticket back to the Bank, and the Bank tells it
whose site this is. Anyone can lie to an Internet Server about who they are;
nobody can produce a ticket for a name they do not own, and a ticket somebody
copies is worth exactly one publish.

- **Pages are filed under the site, not under the name.** Renaming a domain
  moves the website; a name somebody else picks up later starts empty. Filing
  by name meant a brand new domain came with the last owner's website on it,
  which `host_web_test` caught on its first run.

**Easy Deployment has a Servers tab.** The machines that run the network --
Bank Server, Bank Vault, App Server, Internet Server, CCG Server -- are
behind one card now instead of scattered through the role list.

- **Bank Vault is a choice you can pick.** It used to be something only a
  Bank could make: pairing handed the computer the program. Now it installs
  from the release like any other role and pairs over the cable afterwards,
  with nothing to fetch from the Bank.
- **The Vault could not update itself.** It was in the installer's list and
  in the Bank's, and missing from the updater's -- so for three releases
  every Vault fell back to the Bank's depot instead of the public manifest,
  silently. All three lists are now read by the same test, which is the
  second time that exact gap has shipped.

**Start-up is quicker, and updating is not.** The letters land, the tagline
holds for two seconds, and the phone is yours -- about half what it was.
Installing a release goes the other way: the wordmark sits over a bar that
fills for twenty seconds whether or not it needs to. A release lands in about
two seconds and the phone comes back subtly different, which reads as a
glitch rather than an update. This is the one screen allowed to take its
time.

- An app can now keep something on the phone (`api.save` / `api.load`), one
  file per app, deleted with the app. Website Crafter's draft lives there.
  The Bank's app records are for things other people have to see.
- An app can now reach the web (`api.web`). There is one Internet Server per
  network, so there is nothing for an app to address: it asks for the web and
  gets the web.

## 9.5.0

Called **10.0 Pre**: three things worth fixing before the Web Update.

**Updates ask first.** A PUMPE no longer replaces itself while you are
holding it. When a release lands the phone stops, fills the screen with what
changed, and waits: Update now, or Later. Later means later -- it asks again
when the phone restarts, and Settings has a Check now button in the meantime.
Automatic is still there for anybody who preferred it; it is simply not what
a phone does unless you say so, and a phone that had updates switched off
entirely is asked from now on rather than sitting on an old release forever.

Only the PUMPE asks. Every unattended machine -- the Bank, the Vault, the App
Server, the 3rd Party Bank Server, the kiosks, the anchors -- still updates
itself, because there is nobody standing in front of one to answer, and a
network where half the machines are waiting for a tap is a network that
splits in half.

- **The release says what changed.** The manifest carries a headline list and
  a name, both derived by the release builder from files in this repository:
  the name from `config.lua`, the headlines from the top section of this
  changelog. Deriving them is the only way the two cannot disagree, and a
  phone showing the previous release's notes would be worse than showing
  none. A release whose changelog section is missing publishes no list and
  fails its own test rather than shipping a stale one.
- The notes are cosmetic, so a malformed entry is dropped and the release
  still installs. Refusing an update over its own caption would strand a
  device for the sake of a caption.
- `release_name` is the one config value an update replaces rather than
  preserves. Every other local setting survives; a device that kept this one
  would name the release it was installed from, forever.

This release is 9.5.0 and is *called* 10.0 Pre. A pre-release that sorts
above the release it precedes would strand every phone on it, and `10.0.0` is
where the Web Update goes.

**Fast Bank Transfer.** Opening an account at another bank used to mean
reading sixteen digits off one screen and typing them into another. The new
bank asks the phone where else you keep money, and the phone knows.

- **The phone moves the money, not the app.** A bank app asks; the PUMPE
  shows what is moving, takes the PIN, and makes the two Bank calls itself.
  The app is told an amount arrived and nothing else -- never the session
  token, never the PIN. A bank is never offered a transfer to itself, and the
  Foxy app is a window onto the Foxy account rather than a second bank
  standing beside it.
- **Coming back works the same way.** Foxy cannot reach into Revolution and
  take money out; the bank holding money is the only one that can authorise
  it leaving. So Foxy asks the phone to open that bank with this account's
  own ID as the destination, and that bank pushes. An app the phone opened
  cannot open another one: two banks handing the same money round would never
  come back.
- Revolution offers it the moment an account is opened, which is the moment
  somebody wants their money there, and keeps a Bring in button beside Move
  out. BuckApp fulfils a handoff too. Both take a destination now instead of
  always asking for one; everything after that first line is the same move it
  always was.
- `host_fast_transfer_test` runs it against a real Foxy Bank Server and a
  real 3rd Party Bank Server with a real PUMPE between them, and counts the
  money on both sides: out of Foxy, into Revolution, and home again.
- The Bank now tells the phone *which* bank an account moved to, not just
  that it moved. Foxy could only say "another bank", which is no use to
  somebody looking for their money and no use to a transfer trying to open
  the app holding it.
- Revolution's Move out button used to start on the last row of a 20-row
  pocket screen and run two rows deep, so half of it was off the bottom and
  the other half sat on top of Home. Every row is accounted for now.

**The modem switch no longer bricks the phone.** Turning the radio off used
to drop your session, and signing back in needed the radio it had just turned
off -- from a welcome screen that has no way through to Settings. You stay
signed in now. The Home Screen, Settings, and everything already downloaded
keep working; anything that needs a server says so plainly.

- A phone that *starts up* with the modem off opens as itself too, from the
  name it last signed in under. That is a label and not a session: it grants
  nothing, and the first thing that phone can do back on the network is sign
  in properly. No session token is ever written to disk.
- Building any client opens every modem on the device, so the App Browser and
  the bank bridge check the switch before they build one. Without that, the
  radio went back on the moment you opened an app.
- Off the network the lock screen opens on a tap. The PIN is checked by the
  Bank and there is no Bank to check it, so keeping the prompt would lock the
  phone for good -- and the money it guards is unreachable from there anyway.
- The Home Screen shows "Offline" where the balance goes. The last number it
  saw is a number from the past, and a number from the past is worse than no
  number.

## 9.4.0

The Bank app is gone. Foxy is the bank.

**One account, one app.** Until now your money lived in two places on the
same phone: a Bank tab built into the PUMPE, and the Foxy app beside it.
Everything from the tab -- the balance, the bet wallet, activity, tax
demands, the Account ID and Bank Transfer -- is inside Foxy's bank section
now, in the same scrolling column as your accounts and Foxy Cash. The Home
Screen has one fewer built-in app, and Settings no longer needs a page turn.

- **Foxy installs itself on first sign-in.** A phone without it would be a
  phone that cannot see its own money, so it is no longer something to find
  in the App Browser. An App Server that is down just means it tries again
  next time.
- The Account ID left Settings with the rest of the banking. It moves money;
  it does not belong beside the modem switch.

**How you pay, and how you do not.**

- **Foxy Pay** is what proximity pay is called now, and it is what a Foxy
  account uses to pay a shop: stand in front of the kiosk and it finds you.
  It works exactly as it did.
- **Portable Mode is standard.** A kiosk builds the basket on the customer's
  phone by default rather than only when somebody turned it on.
- **Code Pay is extinct on a Foxy account.** Typing a kiosk code is refused,
  by the Bank rather than by the phone -- the screen is gone either way, and
  a rule that only exists in the client is a rule that holds until somebody
  edits the client. Foxy Pay is a route of its own rather than a flag on the
  code route, because an offer is *addressed*: the kiosk chose who may pay
  it. A flag would have been the client's word for how it came by the code.
- **Send Money is gone from the phone.** Foxy Cash is how a Foxy account
  sends money, and it reaches friends only. That ceiling is what the
  friendship replaces.
- Two codes still work on a Foxy account, because neither is the thing Foxy
  Pay replaced: **cashing out** at a kiosk, which is a kiosk handing you
  money, and **starting a subscription**, which is an arrangement you can see
  and cancel in Subs. A kiosk offers a basket in person; it does not offer a
  daily billing agreement.

**Revolution pays by code, across two banks.** A kiosk belongs to Foxy, so
paying one from another bank means the money has to cross between them. The
paying bank quotes the code, takes the money from its own holder, then tells
Foxy to credit the merchant under a transfer id -- the same three steps,
each safe to repeat, that a Bank Transfer uses. Asking twice with one id
pays the shop once; a refusal refunds, and only silence is left pending for
the holder's bank to ask about. Revolution keeps its own proximity charges
for payments between its own users.

- `host_foxy_pay_test` checks all of it against a real Foxy Bank and a real
  third-party bank server wired together: that a Foxy account is refused a
  sale code and allowed a withdrawal and a subscription, that somebody else
  cannot pay an offer addressed to you even holding its code, that a
  cross-bank payment conserves the money in the world, and that a repeated
  settle credits the merchant once.

## 9.3.1

Adding a Vault failed with "Run Easy Deployment again" and the computer
stopped.

- **The Bank did not know the role it had just created.** 9.3.0 taught the
  installer about `vault` but never added it to `RELEASE.programs`, which is
  the list Easy Deployment serves from. So a computer that had just been made
  a Vault rebooted, asked its Core for `bank_vault.lua`, was told there is no
  such role, and stopped on **ROLE FILE MISSING**. The role is registered now.
- **Handing the Vault its program over the cable falls back to the depot's own
  fetch.** Role programs are not kept on the Bank's disk -- they are fetched
  when somebody installs one -- so on a Bank that had never deployed a Vault
  there was nothing local to hand over. That made the reboot the only path,
  and the reboot was the broken one.
- `host_program_version_test` reads the installer's role list and the Bank's
  together and fails if either knows a role the other does not, or if they
  disagree about which program it runs. It fails against the 9.3.0 files.

## 9.3.0

The Bank is two computers, joined by a cable, and half the size.

**Why.** `bank_server.lua` had reached 287 KB. A ComputerCraft computer holds
1000 KiB and an update needs room for the installed copy and the staged one at
once, so the Bank was updating itself at 844 KiB of an 850 KiB ceiling: six
kilobytes from being a program that could no longer be updated over the air.
Pair Mode had existed since 9.0, but both halves ran this same file -- the
Vault carried 287 KB to use about 25 KB of it -- so having a partner saved the
Core nothing at all.

**What moved.** The Vault now runs its own program, `bank_vault.lua`. It holds
everything that is *about* an account without being its balance: friends and
conversations, Urgent Contact, territories, visas, border registers and the
scans people present to each other, events and tickets, and the records apps
keep. The Core keeps anything where being wrong means money is wrong --
balances, sessions, PINs, the ledger, tax, CCG escrow, pay codes, companies.

- **The Bank updates itself at 715 KiB instead of 844 KiB.** Room for data
  went from 156 KiB to 285 KiB.
- **Clients did not change.** A PUMPE asks the Bank, as it always has, and the
  Core answers or passes the question down the cable. Every action kept its
  name, its payload and its refusal codes.

**Pairing is wired, and there are no codes.**

- Put a wired modem on both Bank Servers and run cable between them. The
  pairing screen shuts the wireless modems, lists the Bank Servers answering
  on the cable, and pairs with the one you press. There is nothing to type: a
  code proves nothing the cable has not already proved.
- **Wireless pairing is refused.** The two halves now answer parts of the same
  request, so the link between them is on the path of a player's request
  rather than beside it. A wireless modem shares the air with every pocket
  computer on the server and stops existing when the chunk unloads.
- Whichever half holds the accounts stays the Core, so pairing can never
  strand a live ledger behind a half that does no banking. The computer that
  becomes the Vault fetches `bank_vault.lua` over the cable and restarts into
  it by itself.
- The dashboard shows the link, and its PAIR button pairs a replacement Vault
  if one is destroyed or a cable is cut.

**Three rules hold the split together.**

- **The Vault never touches a balance.** When something it owns has to move
  money -- a ticket bought, a note paid in a conversation -- it asks the Core,
  which does both sides of the move in one step under a move id. Asking twice
  with the same id returns the first answer rather than moving the money
  again, so a lost reply is harmless. A Vault that is broken, lying or
  switched off cannot invent money or lose any.
- **The Vault never decides who is asking.** The Core authenticates every
  request and passes down an identity. Session tokens and PINs stop at the
  Core and never travel.
- **A Bank with no Vault still banks.** Balances, transfers, pots, pay codes,
  the bet wallet and escrow all work with no Vault paired or with the cable
  cut; the Vault's own features say so plainly instead of failing oddly.

**The two hot paths never cross the cable.** `PUMPE_POLL` and
`ACCOUNT_SUMMARY` are called by every phone several times a second. Unread
counts, ringing calls and open scans are pushed up by the Vault as they
change, and the Core answers polls out of its own memory. A pushed entry
carries its own expiry, so a push that stops arriving cannot leave a phone
ringing forever.

**Easy Deployment moved back to the Core.** Through 9.2 the Vault held it, on
the reasoning that a Vault was idle and the Core was not. Both halves of that
died here: the Vault now answers player requests, and -- worse -- a Vault that
holds the installer is a Vault you cannot reinstall once it breaks.

**Upgrading.** A Bank arriving from 9.2 still holds every conversation,
territory, visa, event and app record in its own state file. Pairing a Vault
hands each table over and clears it, one at a time, acknowledged before the
Core lets go, so an interrupted handover leaves the data on the Core rather
than nowhere. It runs on every boot and is silent once there is nothing left
to move.

- `host_vault_split_test` checks that both halves agree on which routes the
  Vault answers, that no route exists on both, that the Core keeps none of
  what it handed over, that a PIN never crosses the cable and is checked
  before anything is forwarded, that a replayed move id moves money once, and
  that the poll asks the Vault nothing.
- `host_vault_migration_test` checks the handover, including that an
  interrupted one keeps the data and that the numbering counters travel --
  without them the Vault would start at one and write a second
  `CHAT00000001` over somebody's conversation.
- `tests/bank_pair_harness.lua` stands up both real programs and wires their
  two ends of the cable together. Every test of a moved feature runs through
  it, because a stub Vault is always more forgiving than the real one, and
  that is exactly how the "app has no id" bug reached a player.

## 9.2.3

The 3rd Party Bank Server and the CCG Server never updated themselves.

- **Neither called `net.autoUpdate`.** Every other role on the network keeps
  itself current; these two stayed on whatever release installed them. A 3rd
  Party Bank Server set up in 9.0 was still running the 9.0 file three
  releases later, and nothing on the network could move it. Both update
  themselves now, like everything else.
- **The builder stamped `PROGRAM_VERSION` from a list kept by hand**, and no
  program written after 9.0 was ever added to it, so `bank_app_server.lua`
  shipped for three releases calling itself 9.0.0 even where the bytes were
  current. The list is derived from what is actually published now.
- Both servers show the version they are running on their own dashboard. It
  was invisible on both, which is how one three releases behind looked fine.
- `host_program_version_test` checks that every published program carries the
  release it belongs to, and that every installable role calls
  `net.autoUpdate`. It reads the manifest and the installer rather than a
  list of its own, and fails against the 9.2.2 files.

## 9.2.2

Easy Deployment can no longer strand a computer on a role it does not know.

- It **updates itself on every boot**, not only the Bank's. A computer whose
  role was added to a release after its own copy was installed had no other
  way to learn about that role: the lookup failed, and the update that would
  have fixed it never ran because it only ran for the Bank.
- A boot marker naming an unknown role now **opens the role picker** instead
  of printing UNKNOWN ROLE and stopping. A computer always has somewhere to
  go.
- Together these are why a 3rd Party Bank Server installed before 9.2.1
  stayed broken after the Bank updated: the fix reached the network, but not
  the one computer that needed it. It heals itself now.

### Recovering a computer that is already stuck

A 3rd Party Bank Server sitting on the UNKNOWN ROLE screen predates this
fix, so it cannot fetch it. On that computer:

```
wget https://raw.githubusercontent.com/totallyrat/computercraftbank/main/startup.lua /pumpe/installer.lua
reboot
```

## 9.2.1

A 3rd Party Bank Server would not start after it was installed.

- Installing a role writes a boot marker naming it, and on the next reboot
  the installer looks that name up. `tpbank` was built as a role table
  inline at the point of install and never added to the role list, so the
  lookup failed and the computer refused to start with **UNKNOWN ROLE
  tpbank**.
- The same gap stopped it auto-updating: that path looks the name up too,
  and silently did nothing when it came back nil.
- It is a real, hidden role now -- hidden because it is reached through the
  BANK SERVER menu rather than the role list, not because it is any less of
  a role. There is one definition of it rather than two.
- `host_installer_roles_test` now checks that every role the installer can
  install is one it can find again, reading the installer's own tables so a
  role added in future is covered without anybody remembering to. It fails
  against the 9.2.0 file.

## 9.2.0

Apps can sell things, and there is a second third-party bank worth banking
with.

### In-app purchases

- `api.purchase{ id, name, amount }` sells something; add `period = "day"`
  and it is a subscription charged every in-game day until it is cancelled.
- The money goes to the account that published the app -- the company owner
  behind its developer account -- less **30% to the government**, taken by
  the Bank rather than trusted to the app or the seller.
- **The app never sees money, and is never told a purchase went through by
  anything but the Bank.** It reads `api.entitlements()`, which is the
  Bank's own record. An app cannot decide for itself that somebody has paid,
  and cannot see or claim another app's purchases.
- The phone prices it, shows the tax and who is being paid, and takes the
  PIN. A purchase is spending, so it is refused for the same reasons any
  other payment is -- a tax demand outstanding, or the money moved to
  another bank.
- A subscription nobody can pay for on a given day **stops** rather than
  running up a debt. Cancel one under Settings -> App Settings.
- Publishing an app is when the Bank is told who owns it, because it is the
  only moment anybody knows both the app id and the developer.

### Yap Social, and Yap Boost

- Yap is **Yap Social** now, and the first app with something to sell.
- **Yap Boost** puts your yaps above everything else in everybody's feed.
  Ten for one yap, or twenty a day for all of them.
- A boost bought on one yap lifts **that yap and nothing else**, and only
  your own -- otherwise anybody could push anybody's post to the top for ten
  dollars.
- A cancelled subscription stops boosting, because the app reads whether the
  entitlement is active rather than whether it exists.

### Revolution, and banks with terms of their own

- A bank app declares its own terms in its header, and its server enforces
  them:

  ```lua
  -- PUMPE BANK APP: Revolution
  -- PUMPE BANK CLEARING: 1
  -- PUMPE BANK FEE: 0
  ```

- **Revolution** is the first: no fee on anything, and one in-game hour
  before money is spendable. Slower than Foxy on purpose, and free where
  Foxy charges ten per cent.
- **Proximity pay** is what it is built around. Open a charge, hold your
  PUMPE out, and whoever is standing next to you pays it from theirs. No
  kiosk, no fee.
- Money that has not cleared cannot be spent or moved on, and a bank that
  declares no terms behaves exactly as BuckApp always has: no wait, no fee.
- Apps can ask the phone where it is with `api.position()`, which is what
  proximity pay needs. A network without GPS anchors gets nil rather than a
  guess.

## 9.1.0

ComputerCraftGaming moved to its own computer, which is what gives the Bank
room to grow again.

### CCG runs on a CCG Server now

- Lobbies, games, outcomes and the Survivor simulation all live in
  `ccg_server.lua`. Install it from Easy Deployment as **CCG SERVER**.
- It was a tenth of `bank_server.lua`, a file that had reached **849 KiB of
  the 850 KiB** a ComputerCraft computer can update itself through. The Bank
  is now at **823 KiB**, and any Bank change is possible again.
- The CCG console and the PUMPE's betting screens talk to the new server.
  The **Bet Wallet stays on the Bank**, because it is money.

### The Bank still owns every penny

The split is drawn so that the worst a rogue, broken or switched-off CCG
Server can do is freeze wagers and choose the wrong winner:

- A wager goes into **escrow on the Bank**. The CCG Server can put money in,
  and can say who won, and that is all it can do.
- **It never names an amount.** A settle carries only the winners; the Bank
  multiplies the stake it is already holding by its own copy of the game's
  multiplier. A server asking for a payout of its own choosing is ignored.
- A CCG Server proves itself once with the **operator code** -- the same code
  that installs a Bank -- before the Bank will settle anything for it.
- **Escrow nobody comes back for is refunded by the Bank**, on its own, after
  two hours. Switching the CCG Server off mid-round can no longer strand
  anybody's money.
- A settle the Bank does not answer leaves the lobby open and is retried,
  rather than being marked done while the money is still in escrow.

### Updating into it

- A wager sitting in a lobby when the Bank updates is **given back once**, on
  the first load that finds the old tables. Lobbies were a Bank record before
  9.1 and they are gone.
- Bet Wallets, holds and activity are untouched.

### Also

- The installer test picked roles by tapping a coordinate, so adding the CCG
  Server silently moved the target and it started tapping a different role.
  It picks by the on-screen number now, which does not move.
- The two console tests handed back the same fake server whatever they were
  asked for, so they would have passed with the console still pointed at the
  Bank. They check now.

## 9.0.1

A Bank in Pair Mode would not start.

- Both halves of a pair are one bank, so they share one bank code -- and the
  ledger hostname was claimed outside the Core/Vault branch, so **both**
  claimed `LEDGER_0001`. Whichever started second died with **"Hostname in
  use"**, which in practice was the server that typed the other's code.
- The name is now claimed only by the half that runs `ledgerLoop`. Even
  without the clash a Vault holding it would have been a black hole: a name
  answered by nobody, so transfers into the bank would have gone nowhere.
- The reason this shipped: `host_pair_mode_test` loads both Banks in test
  mode, which returns before any hosting happens, and `host_bank_bootstrap_test`
  stubbed `rednet.host` as a no-op that could never fail. Nothing exercised
  the startup block against ComputerCraft's actual rule. `host_pair_hosting_test`
  now boots both halves on one network with a rednet that throws
  "Hostname in use" the way the real one does, and it fails against the
  9.0.0 file.

## 9.0.0

The Bank can run on two computers, banks other than Foxy can exist, and money
moves between them.

### Pair Mode: two computers, one bank

- A Bank Server asks **Solo** or **Pair** the first time it starts. A Bank
  that has already been answered comes straight up the way it was left.
- In Pair Mode both servers show a six-digit code and both can type the
  other's. Whichever way round you do it, they pair.
- **The split is not down the middle, on purpose.** Everyday banking is a hot
  path where a second radio hop would be felt on every balance check, so the
  Core keeps all of it. What moves to the Vault is the heavy, cold work: the
  update depot and the app record store. That is what was actually crowding
  the Bank's disk and making banking queue behind file transfers.
- Which half is which is decided by **where the data already is**: the server
  holding the accounts stays the Core, whoever typed. A fresh computer can
  never demote a live ledger to a Vault.
- Clients never learn any of this. The depot answers from a different
  computer, which rednet already resolves by name, and app records reach the
  Vault through the Core.
- A Vault only answers the Core it is paired to.

### Banks that are not Foxy

- **Bank Servers are no longer locked.** Pressing one asks which kind it is.
  Foxy's still wants `4040`; a 3rd Party Bank Server does not, because there
  is nothing behind it that could reach the Foxy ledger.
- A 3rd Party Bank Server asks the App Server which **Bank Apps** exist and
  hosts the one you choose. An app declares itself a bank in its own first
  lines -- `-- PUMPE BANK APP: BuckApp` -- and that is the whole
  registration.
- Third-party banks have **their own logins**. A Foxy Account is not an
  account there, and a Foxy session is refused. They also mint no money: an
  account opens empty and everything in it arrived from somewhere.

### The Account ID, and Bank Transfer

- Every account at every bank now has a **sixteen-digit Account ID**, the
  first four digits naming the bank that holds it. It is the one thing every
  bank on the network agrees on, and it is enough on its own to find where
  money lives.
- **Bank Transfer** moves everything you have to any Account ID. Your bank
  account here closes behind it, so the Bank tab will not open, and the same
  feature from the other bank brings it home -- money arriving is what
  reopens an account.
- A transfer is done in three steps, each safe to repeat: the money leaves
  the balance into a pending record, the far bank is asked to credit it under
  an id it will only honour once, and only an acknowledged credit clears the
  record.
- **An unanswered transfer is never given back on a guess.** A refusal
  carries a code, so nothing was applied and the money returns. Silence
  carries none, so the money stays parked and is settled later by asking the
  far bank whether it ever saw the id. Refunding on silence is how a transfer
  creates money out of nothing, and an earlier draft of this code did exactly
  that until the test caught it.
- Money that lands in a closed account follows it. About twenty places in the
  Bank credit an account, and sealing every one of them is the kind of change
  that misses one, so anything that arrives is forwarded instead.

### BuckApp is a bank now

- BuckApp is **no longer preinstalled**. It left the home screen to become a
  bank of its own, installable from the App Browser, running on the new bank
  infrastructure.
- What is built into the phone in its place is simply your Foxy bank account,
  under the name **Bank**. It stays built in because paying somebody, the Bet
  Wallet and your activity live nowhere else, and a phone that had to
  download an app before it could pay anyone would be a worse phone.

### The new Settings app

- Settings is a paged list now. 9.0 added enough to it that the old fixed
  layout stopped fitting a 20-row pocket screen.
- **Network.** Turn the modem off and the PUMPE leaves the bank network:
  everything that needs the Bank stops, and what is already on the phone
  still opens. The switch is on the client itself, so signing in and the lock
  screen are covered too rather than only the screens that went through one
  wrapper.
- **Storage.** What is free, and what the phone is holding, app by app.
- **Updates.** Turn automatic updates off and this PUMPE stays on the version
  it has. Kept on the device rather than in `config.lua`, which an update
  rewrites.

### Also

- `lib/util.lua` gained the Account ID format and the apply-once rule,
  shared by Foxy and every third-party bank. It went there rather than into a
  library of its own because a brand new `lib/` file would be downloaded by
  nobody: an updater fetches the shared files it was built knowing about, so
  a Bank updating into 9.0 would have landed without it and failed to load.

## 8.5.0

Three APIs any app can use, the App Settings screen that governs them, and
Yap Chat, which uses all three. Also the fix for Yap not being able to post.

### Fixed: an app could not write anything

- Every app request reached the Bank without the id the app was installed
  under, so posting, liking, replying and deleting all came back **"That app
  has no id"**. Yap shipped in 8.4.0 unable to post.
- `api.request` now stamps the app id onto every call. It is copied onto a
  fresh payload rather than into the app's own table, so an app still cannot
  name itself, or reach another app's data by claiming its id.
- The test that missed this was the cause: its fake Bank accepted a request
  the real Bank rejects. It now enforces the id, and fails against the 8.4.0
  code.

### The Pin API

- `api.pin("Unlock Yap Chat")` puts the PUMPE's own PIN pad up and returns
  true or false. The app never sees the PIN, so it cannot store or replay
  one.
- Five wrong guesses shut the API for a couple of minutes. The app holding it
  is the thing being defended against, not the person typing.

### The Notification API

- `api.notifications.ask()` asks once and remembers the answer — including a
  refusal, so an app cannot put the question up again every time it starts.
- `api.notifications.send{ account_id =, title =, body =, style = }` sends a
  banner, or a fullscreen alert where that is allowed. Across accounts it
  only works between friends, with a daily budget per app per sender.
- Every app alert says which app it came from, on the banner and in the
  notification centre, so one is never mistaken for the Bank's own.

### App Settings

- **Settings -> App Settings** lists every app that has ever asked for a
  permission, whatever the answer was, so a "no" can become a "yes" later.
- **Fullscreen notifications are turned on here and nowhere else.** An app
  cannot ask for them; `style = "fullscreen"` arrives as a banner until the
  owner switches it on. Blocking notifications takes fullscreen with it, and
  allowing them again does not quietly bring it back.

### The Urgent Contact API

- `api.call{ account_id =, name = }` raises the same fullscreen ring the
  PUMPE raises for Urgent Contact.
- The ring says which app is calling and who is. Both labels come from the
  install and from the Bank rather than from the app, so an app cannot pass
  its call off as the PUMPE's own.
- The PUMPE's own Urgent Contact and an app's call now run the same code
  rather than two copies that drift.

### Private and disappearing records

- A record written with an `audience` is visible to its author and the people
  named in it, and to nobody else — not by listing, and not by asking for it
  by id.
- A record written with `expire_after_days` goes that many days after
  somebody **reads** it, on every phone at once. `APP_DATA_READ` is what
  starts that clock; reading your own record back does not count, or a
  message would expire the moment it was sent. Nobody opened it, it is still
  there tomorrow.

### Yap Chat

- Private messages between Foxy friends, and the app that uses all three new
  APIs.
- Notifications are asked for before the app is told a single thing about the
  account.
- The whole app sits behind your PIN, so a phone left on a desk is not an
  open inbox.
- A message you have read is gone a day later, on both phones.
- A call button in every conversation.
- Like Yap, it is **not** published: it lives in `apps/` for you to install
  and publish from your own company in the game.

### Also

- A new host test refuses a local that is used above its own declaration.
  That mistake compiles, passes every other test, and only fails in the
  world as "attempt to call a nil value" — it had already shipped twice.
  It caught a third instance in this release before it left the repository.

## 8.4.0

FoxyLogin, a store apps can keep things in, and the first real app written
against both.

### FoxyLogin

- One line is the whole integration:

  ```lua
  local me = api.login({ name = "Yap", scopes = { "friends" } })
  if not me then return end
  ```

- The phone slides up a Foxy sheet naming the app and listing exactly what it
  will see, and waits for a tap. Approve once and it never asks again — the
  second time is straight through, the way a quick sign-in should be.
- The app is handed a profile with **only** the fields it asked for. Scopes
  are `name` (always), `number`, `friends` and `balance`; anything else is
  dropped rather than honoured.
- The app id comes from the install, not from the app's own code, so nothing
  can ask for another app's grant.
- **Settings -> Connected Apps** lists what you have signed into and what each
  one can see, and takes it back.

### A store for apps

- A signed-in app gets a small store on the Bank: `APP_DATA_PUT`,
  `APP_DATA_LIST`, `APP_DATA_DELETE` and `APP_DATA_REACT`. The Bank has no
  idea what any of it means.
- Records are owned by whoever wrote them. Reactions are the one thing anybody
  can add to somebody else's record, which is enough to build likes on.
- Collections are per app, so one app can never read another's.
- Records are small on purpose and the oldest fall off the end. `config.lua`
  holds the limits. This is a notice board, not a database.

### apps/

- A new folder in the repository where apps are written. Nothing in it is part
  of a release: the manifest does not carry it and the App Server does not
  ship it. Copy a file onto a kiosk's `/apps/`, publish it from Dev Mode, and
  it appears in every App Browser.
- `apps/README.md` documents the whole app contract: what `api` gives you,
  FoxyLogin, the data store, and the 26x20 screen every app has to fit.

### Yap

- The first real app. A text social network: post, like, reply.
- The feed puts **your friends first**, then everybody else, each newest
  first. A friend's post carries a `*` and their name in green.
- Scrolling is two tall buttons down the **right-hand edge**, so the posts
  never run under them. `+` at the bottom writes one.
- Tap a post for the whole thing, its replies, and Like. Your own posts can be
  deleted.
- It is deliberately **not published**: `apps/yap.lua` is yours to install and
  publish from your own company.

## 8.3.0

Foxy, an App Browser, an App Server, and a way for anyone to write apps for
the PUMPE. BuckApp keeps working, with a notice on it.

### Foxy

- A new app that puts the Foxy Account and the bank behind it in one place.
  It is **not** built into the phone: you get it from the App Browser, so it
  can move faster than the PUMPE underneath it.
- **Bank** opens on your card, drawn on screen with your name across the front
  and a number that reads like a card rather than an account id, with a light
  band that sweeps across it as it lands. Your balance sits under it.
- **Sub-accounts.** Under the balance are your accounts, and `+ New account`
  makes another — Savings, Rent, Holiday, whatever you name it. Open one to
  move money to any of your others; it never leaves your account, and closing
  one hands its money straight back.
- **Foxy Cash**, under the accounts. Instant, a **2% fee**, and no daily
  ceiling — but only to your friends. Add someone in Friends first. The fee is
  the sender's; your friend gets the whole amount.
- **Account** changes your name and your PIN, with more to come.
- Savings are not a hiding place: while a tax demand is outstanding you cannot
  move money out of your main balance, only back into it.

### BuckApp

- Still works, and will through the next update. It now carries a banner
  saying it is closing down, and a **Move to Foxy** button that opens the App
  Browser.

### The App Browser and the App Server

- **Apps** is a new built-in app: a catalogue of optional apps that are not
  part of the base phone. Installing one shows a filling bar and a tick that
  draws itself; it then sits on your Home Screen like any other app.
- Every byte comes from a **new App Server role**, never from the Bank. That
  is the whole point of the machine: a busy download cannot slow banking down.
  The Bank is asked exactly one question, once, when something is published.
- A download is checked against the size and checksum the store advertised. A
  damaged one is thrown away rather than run.
- An app that crashes is caught: it says so and hands you back the phone.
- The App Server ships with Foxy, so a fresh world has something to download
  before anybody has written anything.

### Dev Mode

- **Dev Mode** in the Service Kiosk's settings. Entering it registers a
  developer account against the kiosk's company owner and creates an `/apps/`
  folder on that computer.
- Drop a `.lua` file in there, open Dev Mode again, give it a name and a
  description, and launch it. It appears in every PUMPE's App Browser.
- Republishing the same file updates the app rather than making a second copy,
  and it keeps its place and its download count.
- An app belongs to whoever published it. Nobody else can overwrite or delete
  it, and a developer can delete their own from the App Browser.
- An app is one file returning one function. It is handed an `api` table and
  nothing else: it can draw and it can make requests as the signed-in account,
  but it never sees the session token or the device file.

### Fixed on the way

- Installing an app deleted the file it had just downloaded, so nothing was
  ever really installed.
- The Easy Deployment role list dropped whatever ran off the bottom of a
  narrow screen. With the App Server added that was the App Server itself; the
  list pages now.
- The Service Kiosk's settings grid ran into its own footer once it had eight
  entries.

## 8.2.0

Proximity everywhere, a portable kiosk, and a government that can write to
one person instead of shouting at everyone.

### Proximity Ticket Scanning

- **PROXIMITY SCAN** on the Event Kiosk. Turn it on at the door and the Bank
  asks whoever is nearest with a ticket for *that event* on their screen. They
  accept on their own PUMPE, the name appears on the organiser's screen, and
  the ticket is stamped used. Nobody reads an eight character code out loud.
- A PUMPE showing a ticket now tells the Bank what it is holding up. That
  claim lapses on its own after twenty seconds, so closing the ticket stops
  you being scannable.
- A used ticket stops being held up, so it cannot be scanned twice.

### Proximity Visa

- **PROXIMITY VISA** on the Border Controller. Left on, the gate keeps asking
  whoever is nearest with a travel document on screen.
- Accepting runs the ordinary border check, so entry rules, cooldowns, visits
  and Free Roam behave exactly as typing the code in by hand. Already inside
  means the crossing is an exit; there are no Enter/Exit buttons at a gate.
- The gate pulses redstone for **two seconds**, and the PUMPE popup says so:
  *stand close before you accept*.

### Portable Mode for the Service Kiosk

- A new toggle in POS Settings. A kiosk carried to the customer has no second
  screen to show them, so the sale finds the customer **before** anything is
  rung up: **FIND** asks the nearest PUMPE, they say "That is me", their name
  appears on the receipt, and the operator adds the items.
- Pressing PAY sends the finished basket to that same PUMPE, itemised, and
  they confirm a second time with their PIN. Two confirmations replace the
  customer display.
- A basket already rung up never changes hands. Backing out ends the sale and
  kills its pay code rather than offering somebody else's shopping to a
  stranger standing closer.

### Government messages

- The Admin Terminal can now aim an announcement at **one account** — banner,
  full screen, or a **text message** — as well as at everyone.
- A text message opens a thread between the state and that account. They can
  answer, the terminal can answer back, and **MESSAGES** on the dashboard
  lists every thread with the ones waiting on a reply highlighted.
- Only the government moves money in that thread: it can ask for money or
  send money, and the holder can settle what is asked. They cannot bill the
  state or send it money. Good for a speeding ticket.
- Money paid to a government demand goes to tax revenue, not to another
  account.

### Payments stop while a tax demand is outstanding

- A tax demand handed out as a fine can no longer be dodged by spending the
  balance first. Code payments, sending money, ticket purchases, visa fees,
  the Bet Wallet and Bet all refuse with **Settle your tax demand first**.
- Being paid still works, and so does settling the demand. Paying the
  government inside a government thread is never blocked either.

### Fixed on the way

- CLEAR and NEARBY were drawn at the same spot on the POS receipt, so CLEAR
  could never be tapped. They share the row properly now.
- The Admin Terminal's dashboard ran its last row of buttons off the bottom of
  a 51x19 Advanced Computer once the list passed ten entries. Three columns.

## 8.1.2

Fixes the Bank Server dying on start-up right after 8.1.1 got it loading
again. **Reboot the Bank computer and it repairs itself.**

- `bank_server.lua:380: attempt to call a nil value (global 'logActivity')`.
  The depot bootstrap runs the moment the file is loaded, and when it drops a
  cache left over from an earlier release it logs that to the dashboard feed —
  but `logActivity` was declared 200 lines further down, so it was still nil.
  The feed and its logger now sit above the bootstrap.
- This was waiting to happen since the lazy depot cache landed in 7.x. It only
  fires when the Bank has cached role programs *and* the version changed, and
  8.1.1's load failure was hiding it.
- `tests/host_bank_bootstrap_test.lua` loads the Bank the way ComputerCraft
  does, with `PUMPE_TEST_MODE` off, so everything that runs before that guard
  is covered: a stale cache being dropped, an automatic-update restart, and a
  cache already stamped for the running release. `PUMPE_TEST_MODE` returns
  early, which is exactly why no existing test could see this.
- A static sweep for the same shape — anything the load-time path touches that
  is declared later — now comes back clean.

## 8.1.1

Fixes the Bank Server refusing to start. **8.0.0, 8.0.1 and 8.1.0 cannot run
the Bank; use this instead.**

- Lua allows 200 local variables per function, and a program's whole top level
  counts as one function. `bank_server.lua` sat at 187 through 7.1.0 and my
  two new government-key constants in 8.0.0 pushed it to 189, past what
  ComputerCraft's Lua accepts: `function at line 5257 has more than 200 local
  variables`, with nothing loading at all. `luac` on a desktop still accepted
  the same file, which is why the test suite never saw it.
- Related constants are now grouped into tables — deployment settings, the
  published file lists, the social limits and the dashboard's status — which
  brings the top level down to 162 with room to work in.
- `tests/host_local_limit_test.lua` measures every program the way the parser
  does and fails above 175, so this cannot reach a release again.
- Dropped two dead declarations found on the way: an unused online-update
  backup path, and an empty extra-file list the Bank iterated for its own
  role.

**Recovering a Bank that will not start:** reboot the computer. Easy
Deployment repairs the whole Bank runtime from the public manifest before
launching it, so one or two reboots brings it back on its own.

## 8.1.0

The first Bank Server no longer needs the release on a drive.

- Choosing **Bank Server** now downloads the Bank's runtime straight from the
  public release manifest over HTTPS, verified file by file and committed
  atomically. A clean computer needs nothing but `startup.lua`, which is the
  point of Easy Deployment: anyone can add the whole system to their world
  from one file.
- Only the Bank's own seven files are fetched. Role programs stay out of it —
  the Bank pulls each one into `/updates` on demand the first time somebody
  installs that role — so a first install moves about 320 KiB instead of
  600 KiB.
- A release package beside `startup.lua` is still the offline route. When HTTP
  is switched off or the manifest cannot be reached, Easy Deployment says
  **NO ONLINE RELEASE** with the reason and installs from the local package
  exactly as before.
- A published file that fails its checksum rolls the whole install back and
  starts nothing, same as every other install path.

## 8.0.1

Hardening for the update path itself. 8.0.0 installs correctly — a shipped
6.9.1, 7.0.1 and 7.1.0 updater each accept it, and a 7.1.0 Bank was walked
through the whole download, checksum, merge and commit against the published
files — but two ways for a device to strand itself were still open.

- **An updater that names no expected files no longer rejects the whole
  release.** It treated every published entry as unexpected, which is the bug
  that had every client silently falling back to the Bank's depot before 8.0.
  A caller with no list now checks each entry's shape — safe path, size,
  checksum — and installs what its role needs. An unsafe path is still
  refused.
- **The Bank writes out its own copy of the published file list again.** 8.0.0
  read it from `lib/update.lua` to keep the two from drifting, but that meant
  a Bank whose updater was older than its program got `nil` and could not
  update itself out of the skew — the exact failure that has cost this project
  three releases. The lists are kept in step by a test instead.

## 8.0.0

A rebuilt PUMPE home screen, a new start-up and sign-up, a clearer
notification centre, and an Easy Deployment that puts the phone first.

### The home screen

- Small icons in a grid with the app name underneath, the way a phone lays
  them out, instead of four large two-line tiles. Every app now fits on one
  page with room to grow, on a 26x20 pocket and on a wider screen alike.
- **Favourites became the dock.** The four you pick sit under every app page
  rather than taking a page of their own, so they are always one tap away. An
  empty dock slot opens the picker; so does **Edit Your Dock** in Settings.
- Unread counts sit in an icon's corner as a badge rather than replacing part
  of its label.
- The header carries your name and your balance; the notification centre is
  still the last page, and its dot turns to `!` when something is waiting.

### Start-up and sign-up

- The PUMPE now opens with its wordmark landing one letter at a time, three
  blinks, then **Small yet Mighty** before anything else happens.
- Sign-up asks one question first — new account, or one you already have —
  then username, then PIN, and ends in a six-step guide to the phone.
- **The guide lives in Settings** under *How PUMPE Works*, so it can be read
  again at any time rather than only once.
- The pronoun step is gone. Nothing displayed it, and the sign-up is three
  steps now.

### The notification centre

- Each alert is a row of its own: a coloured bar for its kind, the title, the
  time it arrived, and the first line of the message. Read alerts fade.
- **Tap an alert to read it in full** on its own screen.
- Longer than one screen now scrolls, instead of silently showing only what
  fit.

### Easy Deployment

- Checks for a newer Easy Deployment **before the menu opens**, on screen, and
  installs it if there is one. Roles that a release adds are therefore on the
  menu the first time it is drawn rather than the second.
- **The PUMPE gets the whole first screen**: a block-letter title, what the
  phone is for, and one button to install it. Every other role is behind the
  **down arrow** at the bottom.

### Fixes

- **The government key did not work.** Releases before 7.1 shipped
  `CHANGE-ME-GOVERNMENT-KEY` as the placeholder, and every Bank that
  self-updated kept it, because an update preserves local settings. The
  documented `Government1234` was therefore rejected on every Bank that
  reached 7.1 by updating rather than by a fresh install. A retired
  placeholder now means "unset", and a release can name a setting it is taking
  back (`config_resets`) so this cannot happen silently again.
- **Clients could never update themselves over the internet.** A role that
  passed no path list of its own made the validator treat every entry in
  `files` as unexpected and throw the whole release away, so every device fell
  back to the Bank's rednet depot without saying so. Roles now fall back to
  the published set, which is one shared list the Bank uses too.
- `lib/update.lua` carried a 154-line copy of itself, spliced into the middle
  of `fetchManifest`. It was harmless — the duplicates were identical — but it
  cost every device 5.8 KiB.
- Captions and alert text no longer inherit whatever background colour was set
  last, which put a red badge's colour behind the word "Friends".

## 7.1.0

The Tax Controller becomes the **Bank Admin Terminal**, and the government can
now talk to every PUMPE at once.

### Bank Admin Terminal

- New protected Easy Deployment role, downloaded with the same code as the
  Bank Server. It keeps every tax control the Tax Controller had — periods,
  rates, revenue, audits, state deposits, bank statistics — and adds the rest
  below.
- The government key now defaults to `Government1234` and is **changed from
  inside the terminal**. The live key lives in the Bank database rather than
  `config.lua`, so it no longer needs a file edited on the Bank.
- **Account approval** can be switched on, after which every new Foxy Account
  waits for approval before it can be used. Existing accounts are never held
  by switching it on.
- **Add money** and **remove money** on any account, both written to the
  transaction log and announced to the holder.
- **Ban** and unban an account. A ban ends the holder's live session at once.
- **Tax demands** of any amount. A demand is owed, not seized: it appears in
  the holder's BuckApp and is paid with their own PIN, so money never moves
  without them.

### System-wide announcements

- Announcements reach every account as an ordinary alert, and as either a
  **banner** across the top of whatever app is open, or a **full screen**
  notice that stays until **Continue** is pressed.
- A full screen announcement keeps returning until that phone acknowledges it,
  and acknowledging on one phone does not clear it for anyone else.

### The Tax Controller

- Retired. Install **Admin Terminal** on that computer instead.
- `tax_controller.lua` is still published, as a stub that says so. The release
  manifest's required list is frozen: Bank Servers older than 7.0.1 reject a
  manifest missing an entry they expect, so removing the file would strand
  them.

## 7.0.1

Fixes v7.0.0 being rejected outright by every Bank Server older than it.
**v7.0.0 cannot be installed; use this instead.**

- `extra_files` exists so a release can add a role without stranding older
  updaters, but it was validated *strictly*: an entry the updater did not
  recognise rejected the whole manifest, exactly like an unknown entry in
  `files`. Adding `gps_anchor.lua` in 7.0.0 therefore made the release
  uninstallable on 6.9.1 and earlier, which reported only `CHECK FAILED`.
- Optional arrays are now advisory. An updater installs the entries it knows
  and silently skips the rest, which is what the array was for.
- `extra_files` is frozen at `border_controller.lua` and `ccg.lua`, since
  Banks older than 7.0.1 still reject unknown entries there. Everything added
  from now on is published in a new `optional_files` array, which those Banks
  never read at all. Both are checked leniently from 7.0.1 onwards.
- Verified both ways: a 6.9.1 Bank accepts this release and installs 14 files,
  ignoring the anchor it does not know; a 7.0.1 Bank installs all 15.

## 7.0.0

Proximity Pay: a kiosk offers the bill to whoever is standing closest.

### GPS Anchors

- Added the **GPS Anchor** role to Easy Deployment. ComputerCraft can only
  work out where something is by trilaterating four hosts with known
  coordinates, so on a network with no constellation nothing can locate
  itself. Anchors are that constellation.
- An anchor reads its position from an existing constellation when one is
  there, and otherwise asks for the block coordinates directly. It answers the
  same `PING` ComputerCraft's own `gps host` answers, so vanilla programs see
  these anchors too.
- Place at least four in range of each other, spread out, with at least one at
  a different height.
- Added a signed number keypad so coordinates below zero can be typed.

### Proximity Pay

- Every PUMPE reports its position with the OS poll it already makes, and the
  Bank keeps the map. Positions older than `position_max_age_ms` are ignored.
- The Service Kiosk's new **NEARBY** button offers the cart to the closest
  PUMPE within `proximity_pay_radius` (default 16 blocks).
- That phone gets a full-screen offer with the merchant, the amount and the
  distance. **Not mine** passes the bill to the next nearest rather than
  cancelling the sale, so the wrong person declining does not cost the
  cashier anything.
- Accepting settles through the ordinary payment code, so the PIN rules,
  daily limits and transaction log are identical to every other payment. A
  charge is never made without a tap.

## 6.9.1

Fixes devices reporting 6.9.0 while still running the previous release's apps.

- **The Bank served a stale cached program.** `/updates` caches a role program
  when a client first installs that role, but nothing invalidated it when the
  Bank itself updated. A Bank that moved to 6.9.0 kept handing clients the
  6.3.0 `pumpe.lua` beside the new `config.lua`, so the phone reported 6.9.0
  with none of the new apps. The cache is now stamped with the release that
  filled it and dropped whenever that differs.
- **Clients never received `lib/update.lua`.** It was in the self-update file
  set but missing from the set the Bank serves over Rednet, so a client
  installed that way could not load the self-updater at all and stayed on the
  Bank fallback permanently. Every role now receives it.
- Added a guard against this whole class of fault: each role program is
  stamped with the release it was built for, and a device that finds its
  program and its `config.lua` disagreeing repairs itself immediately rather
  than waiting out the check interval.

## 6.9.0

The PUMPE stops being a list of banking screens and starts behaving like a
phone. Eight home screen apps become four, alerts move into the OS, and the
first page is yours.

### BuckApp

- Everything to do with money is now one app. It opens on your balance, puts
  payments behind **Continue**, and holds the **Bet Wallet** and **Activity**
  alongside them.
- The separate Wallet, Pay, Activity and Bet Wallet tiles are gone.

### Friends

- Messages, Friends and Urgent Contact are one app with a single home screen
  tile, badged with everything waiting inside it.

### Tickets and Customs

- **Tickets** holds both Browse Events and My Tickets.
- **Customs** holds both My Visas and Territories.

### Alerts in the OS

- The Notifications app is gone. Alerts are now a page of the Home Screen,
  reachable by swiping, with a `!` in the page dots when something is unread
  and **Mark all read** on the page itself.
- New alerts drop a **banner** across the top of whatever app is open, then
  the screen repaints underneath it. The backlog waiting at sign-in never
  banners.

### Favourites

- Page one of the Home Screen is now **Favourites**: up to four apps you pick,
  saved on the device. Tap **+ Edit** to choose them.

### Under the hood

- Added `PUMPE_POLL`, one Bank request that carries an incoming Urgent
  Contact, the newest unread alert for the banner, the balance and every
  badge. The OS polls this instead of making three separate calls.
- Both PUMPE tests now verify that every scripted tap lands on a button that
  is actually on screen. That immediately caught a button id collision
  between the Customs hub and the Visas screen inside it, which a drifting
  test would have hidden.

## 6.3.0

Every device now updates itself. The Bank Server is no longer the middleman
for updates, which removes the whole class of failure that broke 6.1.0
through 6.2.2.

- Each role — PUMPE, CCG, kiosks, controllers and the Bank itself — checks the
  public manifest at restart and every `client_update_check_seconds`
  (default 30), and downloads only the files its own role needs. A PUMPE
  fetches `pumpe.lua`, Easy Deployment and the shared libraries; it never
  downloads the Bank or another role's program.
- The Bank's `/updates` is now a cache rather than a stockpile. It fetches a
  role program the first time a client actually installs that role, and drops
  the cache whenever a release needs the room, since everything in it can be
  re-fetched.
- The worst-case update peak falls from 813 KiB to **577 KiB**, leaving
  423 KiB for account data instead of 187 KiB.
- Local configuration survives an update. Each device merges the published
  config over its own, so currency, limits and the government key are kept
  rather than reset to the published placeholder.
- Devices whose ComputerCraft HTTP access is switched off fall back to the
  Bank's rednet depot automatically, so restricting HTTP costs the update
  speed but never strands a device.
- Removed the depot stamp, the depot verifier and the staging-space reclaim
  added in 6.1.0-6.2.1. The new architecture makes all three unnecessary;
  `bank_server.lua` is about 4 KiB smaller despite gaining on-demand fetching.
- Replaced the release builder's update-peak guard, which modelled the old
  whole-release staging, with one that measures the largest single role.

## 6.2.3

- Fixed the Urgent Contact ring never appearing, in or out of an app. The
  shared wait loop created its tick timer before the background timer, so a
  screen that ticks every half second returned and cancelled the three-second
  ring check before it could mature, then started a fresh full-length one. It
  never fired once. The interval is now measured from a global timestamp, the
  way the idle lock always was, and the check also runs before waiting so a
  fast screen cannot starve it.

## 6.2.2

Fixes a PUMPE that crashed at launch with `attempt to call a nil value (field 'setBackgroundTask')`.

- **Root cause.** Easy Deployment's Bank repair path replaced only
  `bank_server.lua` and `lib/util.lua`, then bumped `config.lua` to the
  manifest version. The Bank therefore advertised a release it was not fully
  running: its depot was refreshed to the new programs while `lib/ui.lua`
  stayed behind, and clients installed a new `pumpe.lua` beside the Bank's old
  library. `ui.setBackgroundTask`, added in 6.2.0 for Urgent Contact, was the
  first function that made the mismatch fatal.
- The repair now replaces every shared runtime file — `bank_server.lua`,
  `installer.lua`, and all four libraries — and only reports the new version
  once all of them verified. A partial repair leaves the installed version
  alone so the normal updater finishes the job.
- Raised Easy Deployment's per-file repair ceiling from 256 KiB to 1 MiB.
  `bank_server.lua` passed 256 KiB, which would have silently stopped it being
  repaired at all.
- PUMPE no longer depends on a matching `lib/ui.lua` to start. When the shared
  library is older than the app, Urgent Contact rings from the Home Screen
  instead of taking the whole phone down at launch.
- Added a check that Easy Deployment's repair set covers every file the Bank
  serves to clients, so a partial repair cannot be reintroduced.

## 6.2.1

Fixes an online update that could not physically install. **v6.2.0 should not be used.**

- The Bank stages a complete second copy of the release beside the installed
  one before it commits anything. At v6.2.0 that peaked at 1018 KiB against
  ComputerCraft's 1000 KiB per-computer limit, so the download always failed
  and rolled back. v6.1.0 was already marginal, leaving only 87 KiB for
  account data, which is why Banks with real data never took it either.
- The Bank now reclaims `/updates` before staging when a release will not
  otherwise fit. Every program there is part of the download and is put back
  from the committed files afterwards, so it is the safe space to take. The
  peak drops to 794 KiB, leaving 206 KiB for account data.
- Added a pre-flight disk check. When a release genuinely cannot fit, the
  dashboard now reads **NEEDS n KiB FREE** and the activity log says how much
  is needed, instead of a bare **DOWNLOAD FAILED**.
- A Bank whose depot is missing or half-cleared now boots and repairs itself
  from the manifest instead of stopping at the Easy Deployment repair screen.
  Previously only `border_controller.lua` and `ccg.lua` were tolerated.
- Replaced the release builder's installed-size tripwire, which measured the
  wrong thing entirely and passed v6.2.0, with a guard on the real update
  peak. Publishing now fails if an update would leave under 150 KiB for
  account data.

## 6.2.0

PUMPE starts becoming a phone rather than a bank client. Three new apps join
the home screen: **Friends**, **Messages**, and **Urgent Contact**.

### Friends

- Added the Friends app: your friend list, a name search that finds any Foxy
  Account, and requests you can accept or decline.
- Asking someone who already asked you accepts immediately instead of leaving
  two requests crossing in the middle.
- Repeating a request never queues a second one or raises a second alert.
- The home screen badges Friends with the number of requests waiting.

### Messages

- Added the Messages app: one chat per friend, plus group chats of up to eight
  people.
- Tapping a friend in Friends opens the chat with them directly; a direct chat
  is never duplicated no matter who starts it.
- Messages raise an alert only when a chat goes from read to unread, so a busy
  group cannot flood the 50-entry Alerts list.
- **Send money** and **Ask for money** work inside any chat. A request sits in
  the transcript until it is paid or declined, and paying it takes the PIN.
- The home screen badges Messages with the number of unread messages.

### Urgent Contact

- Added Urgent Contact: reach a friend right now and they get a full-screen
  ring with **Accept** and **Decline**, whatever app they had open.
- Accepting opens a live chat both sides poll several times a second, so a
  typed line appears on the other screen straight away.
- Money moves inside a call too, with the same PIN and fee rules.
- **Hang up** ends it from either side. **Save** is a vote: the transcript is
  written into your normal chat only when both people have pressed it.
- An unanswered call becomes a missed call for both sides after 30 seconds.
- Calls are deliberately never written to the database. A Bank restart drops a
  live call the way a dropped connection would, and only a transcript both
  people agreed to save is kept.

### Under the hood

- Added `ui.setBackgroundTask`, a hook the shared wait loop polls from every
  screen. Urgent Contact uses it to ring from anywhere, the same way the idle
  lock already takes over from anywhere.
- Gave PUMPE Pay, Messages, and Urgent Contact one shared transfer path on the
  Bank, so the 10% processing fee, the `$2,000` daily limit, and the
  transaction log can never drift apart between them.
- Fixed the PUMPE home screen asking the Bank for a fresh summary twice a
  second: it had a five-second throttle and an unconditional refresh right
  after it. The same bug was fixed in the Event Kiosk and Tax Controller in
  6.1.0.
- Capped a conversation at 60 stored messages. Conversations are the first
  PUMPE feature that grows the database on its own, and at roughly 260 bytes a
  message this keeps a busy account well inside a ComputerCraft computer.
- Raised the release builder's footprint tripwire to 640 KiB and documented
  what it is for. It guards against the v6.0 regression that kept a second
  copy of the release in `/updates`; the real ComputerCraft ceiling is
  1000 KiB, and the compact Bank now measures 512 KiB.
- Added `urgent_ring_poll_seconds` to `config.lua`.

## 6.1.0

### CCG Auto Mode

- Added **Auto Mode** to the CCG Bet Console. Pick one game or **Rotate All Games**, type a stop code twice, and the console opens lobbies, starts each round once every joined player is ready, shows the result, and opens the next lobby on its own — forever.
- Auto Mode only turns off when that same code is typed back in. A wrong code leaves it running.
- Auto Mode is saved to the console, so a reboot or an automatic update comes back straight into the arena instead of the game menu.
- Added `ccg_auto_start_seconds` and `ccg_auto_next_seconds` to `config.lua` for the ready countdown and the pause between rounds.

### A cleaner update cycle

- Replaced the checksums that were pinned into `bank_server.lua` for `border_controller.lua` and `ccg.lua`. Both are now published in the manifest's `extra_files` array, downloaded in the same verified, atomic commit as everything else, and no longer need the release builder to rewrite Lua source.
- Kept the manifest's `files` array byte-compatible with the v5.2.1 updater, which rejects entries it does not recognise; older Bank Servers ignore `extra_files` and keep updating.
- Added a `/updates/.depot` stamp. A Bank that arrives from an older release verifies every depot program against the published manifest once, repairs whatever does not match, and stamps the depot instead of relying on hard-coded checksums.
- Made the release builder stamp `INSTALLER_VERSION` from `config.lua`, and made Easy Deployment trust the downloaded file's own version rather than the manifest's. A release published with a stale stamp used to reinstall the same bytes and reboot forever.
- Added `tools/run_tests.sh` and a publishing guard that fails if `release_manifest.json` does not match the files in the repository.

### Faster, quieter clients

- Clients now ask the Bank Server for its version over the connection they already hold and only launch Easy Deployment when a newer release actually exists. Every dashboard tick used to load the 45 KiB installer, make a public HTTPS request, and pull a full deployment manifest.
- Added `client_update_check_seconds` (default 60) so client checks are separate from the Bank's five-second internet poll.
- Stopped Easy Deployment from contacting the internet when booting an installed client role or running an automatic check. Only the Bank Server and an unassigned installer use the public manifest now, which is what the README always claimed.
- Fixed the Event Kiosk and Tax Controller dashboards asking the Bank for fresh statistics twice a second; both now refresh every five seconds and immediately after anything changes. The Border Controller dashboard polls visitor counts every five seconds instead of every second.

### Interface work

- Rebuilt the Easy Deployment role picker: a two-column card grid on wide screens, a single column on pocket-sized ones, the installed role and version in the footer, and a **START ROLE** button on a computer that already has one.
- Made the installation screen repaint only the parts that change instead of clearing the display for every 6 KiB chunk, so the progress bar no longer flickers.
- Rebuilt the CCG console layout around a shared header, content band, and footer, so lobbies, results, and the game picker fit a 1x1 monitor and a large wall equally well.
- Touch screens now flash a pressed button the same way mouse clicks always did.
- Confirmation dialogs wrap their text everywhere. Kiosks used to truncate the description to one line, hiding what the customer was approving.
- Made `ui.message`, the touch keyboard, and the PIN pad lay themselves out from the available height, so nothing is pushed off a short screen; the keyboard's space bar no longer overlaps **CANCEL**.
- Right-aligned the header clock and gave the Bank Server dashboard a third statistic (live CCG games) plus an Easy Deployment status line.

## 6.0.3

- Removed the Bet app's six-character lobby-code restriction. Its touch and physical-keyboard input now accepts letters and numbers with no fixed length.
- Added a horizontally scrolling code field so long mixed codes remain editable on the PUMPE's native 26×20 screen, while the complete normalized code is sent to the Bank.
- Left CCG lobby generation and console behavior unchanged; this patch is isolated to PUMPE input and shared rendering support.

## 6.0.2

- Cut the installed Bank Server footprint roughly in half by keeping Bank runtime files in `/pumpe` and role-specific deployment programs in `/updates`, with no second copy of the Bank, installer, configuration, or shared libraries.
- Made Easy Deployment move a same-drive first-Bank release directly into its compact final layout instead of copying the whole bundle through another staging copy.
- Added automatic recovery for full v6.0/v6.0.1 Banks: the updated installer removes safe legacy depot duplicates, installs the compact Bank program, preserves local configuration, and launches it without requiring the old Bank to start first.
- Added automatic cleanup for the old installer cache, redundant `/pumpe/startup.lua`, duplicate depot runtime files, and abandoned online-update staging or backup folders.
- Kept Easy Deployment behavior unchanged for clients: Bank and Tax remain protected by `4040`, while every role still receives checksum-verified files from the Bank.

## 6.0.1

- Fixed Bank Server and Easy Deployment startup crashes reporting `Too long without yielding` while checksumming large release files.
- Split checksum work into small cooperative slices so first-Bank local installation, `/updates/` repair, deployment manifests, and automatic internet updates keep yielding to ComputerCraft's scheduler without changing checksum values.
- Added a focused Easy Deployment repair for an installed Bank's shared checksum utility, allowing affected v6.0.0 Banks to reach and complete the normal v6.0.1 automatic update.

## 6.0.0

- Added **ComputerCraftGaming (CCG) Bet Play** as a new Easy Deployment role for an Advanced Computer, Ender/wireless modem, and any-size Advanced Monitor.
- Added the PIN-gated **Bet** app to PUMPE. Players enter the big-screen lobby code, choose a unique display name, select their pick, reserve a wager, and wait for the console to start the game.
- Added the separate **Bet Wallet** app with PIN-confirmed transfers to and from the Foxy Account, available balance, held balance, release times, and CCG activity history.
- Added exact 24-in-game-hour payout holds. Winning funds survive Bank restarts and release once into Bet Wallet; they never become spendable early merely because the day number rolled over.
- Added Bank-authoritative **Heads or Tails** with `2×` payouts and **Race** with six colored cars, a server-random finish order, a responsive animated track, and `3×` payouts.
- Added interactive **Survivor** with a PUMPE touch joystick, push action/cooldown, server-simulated movement and collisions, a shrinking circular platform, live big-screen positions, and a `3×` last-player-standing payout.
- Added wager escrow, pre-start leave/expiry refunds, single-settlement guards, short-lived PIN-unlocked Bet sessions, server-side wager bounds, and automatic Survivor refunds if a Bank restart interrupts the live simulation.
- Added CCG console restart recovery. A restored console resumes its active lobby or animation instead of getting trapped behind an already-active game.
- Kept the public release manifest compatible with older v5 Bank updaters. The new `ccg.lua` is downloaded into `/updates/` as a checksum-pinned deferred file and is then served normally through Easy Deployment.
- Expanded the PUMPE Home Screen to four readable 26×20 app pages and added complete 1×1-monitor, PUMPE Bet flow, CCG settlement, hold timing, odds, Survivor control, refund, deployment, and syntax coverage.
- Deferred Home Play and its standalone Pocket Computer controller to a future release, as requested.

## 5.4.0

- Removed Proximity Pay completely from PUMPE, Service Kiosk, Bank routes, GPS state, and active configuration.
- Rebuilt Service Kiosk as a Square-style touch POS with a permanent left receipt, **Favorited**, **All Products**, and **Subscriptions** tabs, `F` favorite controls, side paging, top-corner `+` product creation, and `S` settings.
- Added one-time and subscription product types. Empty-cart **PAY** now opens the touch amount keypad and asks which purchase type to create.
- Moved subscription consent to PUMPE: subscription codes show the per-day price, always require the customer's PIN, settle the first charge immediately, and schedule later daily charges.
- Made Easy Deployment update its own one-file installer directly from the public HTTPS manifest before showing its menu or booting a role.
- Made first-Bank installation entirely local. Easy Deployment verifies the complete release beside `startup.lua`, installs it to `/pumpe`, writes an installer-based boot entry, creates the update depot, and launches the Bank without discovering a nonexistent server or stopping for a second restart.
- Removed `launcher.lua` from all v5.4 runtime and deployment paths. A tiny manifest-compatible copy remains only to migrate Bank Servers whose v5.3 `/startup.lua` still points at it.
- Split Border Controller into explicit **Enter Territory** and **Exit Territory** actions. Temporary visas allow one entry plus its matching exit and then lock permanently, including early exits.
- Added a permanent-document cooldown to reduce citizenship and Free Roam code sharing, while allowing overdue temporary visitors to record their exit.
- Protected Border Controller territory changes and shutdown with server-verified owner PIN entry.
- Added host coverage for local Bank bootstrap, installer self-update, direct Bank restart, POS bounds, compact customer display, product favorites, subscription settlement, border enter/exit, temporary-visa locking, and permanent-code cooldowns.

## 5.3.0

- Added persistent territories, citizenships, one-way Free Roam policies, temporary visa applications, customs review, travel codes, and visitor records to the Bank Server.
- Added 26×20-native **Customs** and **Visas** apps to PUMPE, including permanent citizenship documents, application history, departure days, citizen management, visa review, and Free Roam controls.
- Added the Easy Deployment **Border Controller** role for Advanced Computers, with authenticated territory binding, eight-character travel-code checks, permanent and temporary stay results, and an exact five-second back redstone gate signal.
- Added automatic owner citizenship whenever a territory is created and permanent entry through a citizenship code whenever the destination accepts its source territory for Free Roam.
- Made temporary visas single-stay documents. Their approved day count begins at first border entry, expired documents are rejected, and active travelers remain marked **Visiting**.
- Fixed Bank Server online restarts so a downloaded standalone installer can never take over `/startup.lua`; the server writes a role launcher, marks the update restart, skips Easy Deployment, and relaunches immediately.
- Kept the release manifest compatible with v5.2.1 while adding a checksum-verified Border Controller depot fetch and background retry.
- Added host coverage for the complete territory/visa/border state flow, the five-second gate pulse, the new launcher role, and the expanded PUMPE screen flow.

## 5.2.1

- Reflowed PUMPE for the Advanced Pocket Computer's exact 26×20 character display.
- Replaced the cramped three-column Home Screen with a two-column, three-page app grid so every app name remains legible.
- Added pocket-safe word wrapping to phone buttons, messages, confirmations, onboarding cards, and dense app content.
- Reworked PUMPE Pay and Proximity Pay cards so their labels, status, daily limit, and processing fee are visible without clipping.
- Gave Wallet, Activity, Events, event ticket selection, owned tickets, Notifications, and Subscriptions roomier paged layouts with multi-line content.
- Added a full PUMPE host flow that checks every major app at 26×20 and fails if text or controls leave the screen or a button label needs truncation.

## 5.2.0

- Rebuilt PUMPE around a phone-style, touch-first Home Screen with app icons, two app pages, a status bar, home indicator, rounded cards, animated transitions, and phone styling across every PUMPE app.
- Renamed the customer identity throughout onboarding and settings to **Foxy Account**.
- Added a full three-page onboarding and animated **Setting up your Foxy Account**, **Securing your details**, and **Preparing your PUMPE** stages backed by real device-save, account-refresh, and server-discovery work.
- Reorganized PUMPE Pay into Code Pay, Proximity Pay, and Send Money.
- Increased active Proximity Pay GPS broadcasts to every two seconds and added an animated broadcast/paused screen.
- Added server-quoted Send Money reviews showing the recipient amount, 10% processing fee, total debit, and remaining daily limit.
- Added authoritative Bank Server enforcement of a separate `$2,000` daily Send Money limit, fee rounding that cannot be bypassed with tiny transfers, processing-fee accounting, and legacy-account migration.
- Added a global inactivity Lock Screen after one minute, with time/day display and Bank Server PIN verification after two minutes.
- Added host tests for phone rendering, global inactivity callbacks, transfer fee rounding, and daily-limit boundaries.

## 5.1.0

- Added automatic HTTPS release checks to the Bank Server.
- Added strict online manifest validation, fixed-origin relative downloads, byte limits, checksums, staging, rollback, and automatic restart.
- Preserved the Bank Server's local configuration and government key across internet updates.
- Added quiet version checks before every installed client role launches and while its dashboard remains open; newer Bank Server releases install and reboot automatically.
- Added `release_manifest.json` and a deterministic manifest builder for publishing new versions.
- Added live online-update status to the Bank Server dashboard.

## 5.0.2

- Renamed the standalone Easy Deployment entry point to `startup.lua`, so a new computer opens the touch installer automatically after restart.
- Kept `/pumpe/installer.lua` as the manual way to reopen Easy Deployment after installation.
- Made the Bank Server re-sync its authoritative local scripts into `/updates/` at launch, including upgrades from an existing depot.
- Fixed static pages and confirmation dialogs closing after an unintended 0.5-second timer.
- Reworked the Service Kiosk customer display to fit a 1×1 Advanced Monitor more cleanly at text scale `0.5`.
- Improved compact receipt rows, totals, payment codes, expiry status, and transaction animations.

## 5.0.1

- Added a standalone, touch-first Easy Deployment installer.
- Added protected Bank Server and Tax Controller downloads using code `4040`, enforced by the Bank Server.
- Added first-run Bank Server creation and staging of the authoritative `/updates/` depot.
- Added chunked Rednet downloads, per-file checksums, staging, rollback, and safe startup creation.
- Added automatic downloading of every required shared `lib/` module.
- Added sanitized public client configuration so public role installs do not expose the government key.
- Fixed the shared PUMPE PIN pad crash on key maps without `keys.escape`; Sign In and Create Account now use guarded keyboard bindings.

## 5.0.0

- Added an optional adaptive 1×1 Advanced Monitor customer display to Service Kiosks.
- Added live product, quantity, total, merchant, payment-code, expiry, and payer states.
- Added cart, code-reveal, waiting, success, boot, wipe, and touch-feedback animations.
- Rebuilt all Advanced Computer screens as touch-first interfaces.
- Added an always-visible PUMPE in-game clock.
- Added live event countdowns to event listings, ticket purchase screens, owned tickets, organizer lists, and analytics.
- Added cancellable five-minute payment codes.
- Added Quick Item management, linked-company onboarding, and late company linking.
- Added PUMPE proximity approval prompts and GPS freshness handling.
- Added event inventory, ticket purchase, sales analytics, and one-use door validation.
- Added declaration periods, Smart Declare, follow-up tax-difference payments, company audits, and state deposits.
- Added atomic persistent storage and in-memory expiring authentication sessions.
- Added a safe role launcher and deployment documentation.
