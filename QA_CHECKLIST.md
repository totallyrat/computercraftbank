# In-game QA checklist

Run this after installing into a ComputerCraft world.

## Hardware preflight

- [ ] Bank Server has an open wireless or Ender modem.
- [ ] **Both Bank Servers have a wired modem, joined by networking cable, with both modems right-clicked so they light up.** A Bank is two computers since 9.3 and they will not pair over the air.

## FoxyOS 19 (19.0.0)

Nothing in 19 was tried in a world before release: what was run is the same code in a simulator. The sections below this one name buttons as they were before 19.

### What a simulator cannot show

- [ ] Hold a key while typing a long message in **Messages**: no letter is lost, the last word stays in view, and nothing flickers. Again in a chat somebody is writing to you in.
- [ ] Paste (Ctrl+V) into a box; the scroll wheel on every long list; the arrow keys and Tab in a form.
- [ ] On a **monitor** (Event Kiosk, Delivery Terminal in Pickup mode, Border Controller): tapping a box brings up the drawn keyboard, and the tabs on the last row are easy to hit.
- [ ] The rounded corners look round on an Advanced Computer, an Advanced Pocket and a monitor at the text scale you use.

### Money, once each

- [ ] Foxy Cash to a friend; Foxy Pay at a till; an order in **Shop** with a discount code; a ticket from the queue; a bet on the roulette table (three spots at once, one taken off again) and what it pays.

### Update from 18.4.1

- [ ] Cancel the update on one Pocket: its apps still open and look as before. Then **Settings, Updates, Check now**: it updates, and its apps follow within ten minutes.
- [ ] Every other device installs by itself after 30 seconds and comes back on its own screen.

### Devices

- [ ] Delivery Terminal: an order sent out, and one collected by typing its code. Event Kiosk: a new event on one form, a ticket checked at **Door**. Border Controller: somebody let through and somebody refused. CCG Home: pair with the code typed on the page, play Snake. CCG Casino: the console's tabs, and Trivia. Music Player: sign in, play, the wall display. Radio Broadcaster: a song from **Add** to on air.

## FoxyOS 18.4.1 (18.4.1)

- [ ] A Pocket that said "needs the FoxyOS 18.4 update" in Music: after 18.4.1 installs itself, Music opens with its Music, Search and Me tabs.
- [ ] A Music Player stopped with an error since 18.4.0: hold Ctrl+R; it downloads 18.4.1 (circles, 30-second countdown) and starts on the new screens.
- [ ] Install a 13th app: it installs. At 30 apps: *30 apps is the most*.
- [ ] Cover Creator: paint three colours into one 2x3 block (two pixels across, three down): one of them changes on the canvas straight away; Done, and the cover looks exactly like the canvas.

## FoxyOS 18.4 (18.4.0)

Update the Bank (Core and Vault) first, then the Music Server, then the App Server, then Pockets and Music Players. On 18.3.1 they install it by themselves after 30 seconds. Nothing in 18.4 was tried in a world before release: every line below is a first run.

### Music (Pocket)

- [ ] The bar along the bottom: **Music**, **Search**, **Me**, the one you are on lit. The top row says what is playing (or *No Music Player*); tapping it opens Now Playing. **<** at the top left leaves the app.
- [ ] **Music**: a new listener sees a line about filling the top. Rows of covers, three across; **< >** turn a row; the scroll wheel moves the page, down to **EVERY SONG**. **+** on a song queues it.
- [ ] Play songs, heart one, play one twice: **Recently Played**, **Favorites** and **Replayed** appear on top.
- [ ] Tap an artist's name (in a list, under a cover, on Now Playing): their profile. A song crediting two artists asks which.
- [ ] **Search**: the genres and the artists; a genre opens its songs and **> Play the mix**; typing finds artists, genres and songs.
- [ ] **Me**: your plan, **+ New playlist** (name, cover, songs), your playlists as covers; a playlist's **Edit** makes it private; **FoxyMusic+** joins and cancels.
- [ ] **Now Playing**: **On <player> v** changes the Music Player; the radio giveaway's **Call** still works.

### Genres, mixes and charts

- [ ] Upload in Music for Artists: after the artists, the genre (pick one or **+ A new genre**). It shows on Search with a count.
- [ ] A genre with more than fifteen songs: its Mix has fifteen, the same all day and different the next in-game day.
- [ ] After some plays, the next day: **Charts** has Top Songs and Top Artists.

### Covers

- [ ] After the Music Server updates, every old cover is gone (grey note squares).
- [ ] Music for Artists → **Songs**: your uploads and songs that credit your profile (the Music Server's too); **+ A cover** (12x12, square) and **+ A genre**.
- [ ] Music Server → Library → a track: **+ COVER** and **GENRE**; changing **ARTIST** to "A & B" gives B a profile.

### Music Player

- [ ] Its screen: **Music**, **Search**, **Me**, **Radio** along the bottom, what is playing along the top; tap it for Now Playing (with the heart and the artist's name to tap).
- [ ] **Me → Every song, and downloads**: the list, with **v** to keep a song (FoxyMusic+). With the Music Server off, the Music tab is the downloaded songs.
- [ ] **Me → Upload a song**: drop a `.dfpwm`; title, artist, genre. **Me → Sign out** asks first.
## FoxyOS 18.3.1 (18.3.1)

Devices on 18.3.0 still need **Install** pressed for this one; after it, updates install by themselves. Nothing here was tried in a world before release.

- [ ] A server running when a release lands (the Music Server, say): the banner says *Installing in 30s unless you cancel* and counts down; leave it and it installs and restarts. **Cancel & Delete** keeps the old version, and it does not ask again for half an hour.
- [ ] Restart a device with a newer release out: the circles in its own colour while it downloads, then the question with *Installing by itself in 30s*; leave it and it installs, with a few rounds of circles, and restarts.
- [ ] A Pocket: the same countdown under POCKET; Cancel & Delete keeps it until **Settings → Updates → Check now**. Settings says *Auto: 30s to say no*.
- [ ] Easy Deployment, installing a new program: the circles while it downloads, and the question waits for an answer (no countdown).

## FoxyOS 18.3 (18.3.0)

Update the Bank (Core and Vault) first, then the Music Server, then the App Server, then Pockets, Music Players and Radio Broadcasters. Nothing in 18.3 was tried in a world before release: every line below is a first run.

### Music for Artists

- [ ] After updating, the Pocket offers **Music for Artists** (by Foxy) the way it offered Radio. Music has no Upload tab any more.
- [ ] **You → Create your profile**: name, a line, then the Cover Creator (16x12, fits a Pocket screen). The profile shows the cover with today, songs and plays beside it; **Your profile in full** scrolls with ^ v and the wheel; Edit and Cover work.
- [ ] **Upload**: drop a `.dfpwm`, title it, credit "You & Friend", draw a cover. Then **Artists** has Friend, *From credits*. Friend makes a profile with that exact name: it is theirs, with the song. A third person trying the same name: *is somebody else's profile*.
- [ ] Upload from FoxyCloud without a cover, then **Your uploads, covers** → give it one.
- [ ] Free account: *Today: 2 of 2 uploads* after two, and a third is refused.

### Music

- [ ] **Library**: six rows with covers, two across; < > turn a row; ^ v and the scroll wheel move the page. Tapping a song plays it on your Music Player and goes to Now.
- [ ] **Now**: cover on the left, title and artist on the right; <3 turns into *<3 Yes* and the song is on Your Favorites. On a State Radio with a cover and a song without one, the radio's cover shows.
- [ ] **+**: name, cover, tick songs, Done: it opens, *Public*, and **> Play** plays it from the top. A friend sees it on their Playlists row; **Edit → Make it private** hides it from them.
- [ ] Play a song a few times and listen to a radio: **Recently Played**, **Popular** and **Radio Hits** fill in; the artist's profile counts you in *today*.
- [ ] **Plus** tab: FoxyMusic+ joins and cancels as before.

### Covers elsewhere

- [ ] Music Server → Radios → a radio → **+ COVER**: draw one; Pockets tuned to it show it on Now.
- [ ] Radio Broadcaster → Station → **COVER**: the station's cover, on its listeners' Now.
- [ ] The Music Player's own Now Playing has the cover on the left.

## FoxyOS 18.2 (18.2.0)

Update the Bank (Core and Vault) first, then the Music Server, then Music Players, CCG Casinos and Pockets. Every one of them asks before installing now: press **Install** on each. Nothing in 18.2 was tried in a world before release: every line below is a first run.

### Every update asks

- [ ] Restarting any device with a newer release out: it downloads, then shows **Install** / **Cancel & Delete** on its own screen. Cancel boots the old version. Leave it a minute: it boots the old version by itself.
- [ ] A running server (the Music Server's dashboard, say) when a release lands: a banner across the top with **Install** and **Cancel & Delete**; taps on the banner do not reach the screen under it. After Cancel it does not ask again for half an hour.
- [ ] A CCG Casino: the question is on the computer's own screen, not the monitor.
- [ ] Easy Deployment: installing anything asks after the download; **CANCEL AND DELETE** leaves nothing behind.
- [ ] Pocket → Settings → Updates: "Always asks first", no automatic switch.

### Company Money

- [ ] Company app → a company → **Money**: the balance, free, Radio+, and recent lines. Discounts are under **Store → Sales and codes** now.
- [ ] Sell something at the till: it lands in Company Money (a "Till" line), not your account.
- [ ] **PUT IN** 100 with your PIN, **PAY OUT** 20 to a friend by name: they get it, with a notification.
- [ ] A company that ran a CCG Casino before: its casino balance is its Company Money, and My Casino → CASINO MONEY still shows it.

### Radio Broadcaster

- [ ] Easy Deployment → **Radio Broadcaster** on an Advanced Computer. The start: a tower sends out three rings, RADIO comes up with the tower as the A, one ring fills the screen, the colour wipes away top to bottom.
- [ ] Set up: sign in as a company owner, pick the company, name, colour, and a frequency (98.4 shows *Free* or *Taken by ...*).
- [ ] **On Air** says static. **ADD** a song: it plays at once on a Music Player tuned there. Queue a break, an ad break (pick up to four ads) and a giveaway (with a prize). **PLAYLIST**: > plays next, ^ v move, x removes, LOOP.
- [ ] An ad break with a friend listening: On Air shows *Last ad break $25*; Company Money has an "Ad breaks" line. A second break within 10 minutes pays nothing (*too soon*).
- [ ] A giveaway: the number shows on listeners' screens; a friend calls; the winner is paid out of Company Money.
- [ ] Turn the broadcaster off for a minute: tuned players hear static (off the air).
- [ ] **Station → GET RADIO+** with the owner's PIN: 100 out of Company Money. Now with the playlist empty it plays songs on its own, and stays on the air with the broadcaster off.
- [ ] Radio+: drop a `.dfpwm` on the broadcaster's screen: *Queued ...*; it plays once and is gone.
- [ ] A State Radio's Now Playing shows the Radio+ station advertised.

### The Radio app and the dial

- [ ] Every Pocket gets the **Radio** app by itself; the Music app has no Radio tab.
- [ ] Radio → Dial: < > and << >>, or tap the slider. Between stations the Music Player plays quiet static; landing on a station shows its name and the player starts it.
- [ ] A Radio+ station: **SAVE**. Favorites: State Radios, **Featured today**, and **Saved**; tapping plays; x forgets.
- [ ] A Music Player's own **Radio** tab: the same dial and Favorites, scrolling with ^ v when they do not fit.

## FoxyOS 18.1 (18.1.0)

Update the Bank first, then the CCG Server, then every CCG Casino, then Pockets. Nothing in 18.1 was tried in a world before release, and the Open Trivia DB download was never run against the real site: every line below is a first run.

### Trivia (Pocket: CCG → Bet, at a table in Trivia mode)

- [ ] My Casino → a table → **TRIVIA** → **TRIVIA MODE: ON**. The monitor skips the wheel: a cyan TRIVIA band with the topic, the question, and four coloured answers A–D.
- [ ] The CCG Server's screen shows a *TRIVIA* line: *Online: ...* when it reached opentdb.com, *Offline* (built-in questions) when it did not. If it never goes online with HTTP enabled, note the exact message.
- [ ] On the Pocket: the question and four answer buttons. Tap one, type a stake: *Pot $50, 0 right. Next $75*. The monitor shows your name and *IN*, but nobody's answer until bets close.
- [ ] Change your answer before bets close: no second stake is asked for.
- [ ] Right: the answer lights up on both screens (the others go grey), then *Right! Your pot is $75*. Wrong: *Wrong. The pot is gone.*
- [ ] Next question, **TAKE $75**: *Taken, held for a day*; the Bet Wallet shows it in Holding. **TAKE** is greyed out while your answer is waiting to be shown.
- [ ] Sit a question out: the pot stays. **LEAVE** with a pot: it is paid.
- [ ] With nobody answering, the answer still shows and the next question follows, for as long as the table runs.
- [ ] Trivia mode off, then pick Roulette: anyone with a pot is paid it. Trivia also comes up on the wheel (one question, then the table moves on and pays the pots).
- [ ] **Asks about**: pick Minecraft; every question is Minecraft. *All topics* goes round them.
- [ ] Ten right in a row is paid without asking (set `ccg_trivia_max_streak = 2` on the Bank to try it quickly).
- [ ] A casino with no money in it refuses a big stake: *This table cannot cover a pot that size right now*.

### Your own questions

- [ ] My Casino → TRIVIA → **Our questions** → **+ New question**: topic, question, the right answer, three wrong ones. It is listed; open it: the right one marked **+**. **EDIT** and **DELETE** work.
- [ ] Write a .txt on your real computer: `# Our town` then `What is our river called? | Foxbrook | Wolfwater | Bearburn | Owlflow`, plus one broken line. Drag it onto the unlocked CCG Casino computer: *Added 1 questions. 1 lines were not: Line 3: ...*.
- [ ] **Asks about → Our questions (n)**: only yours come up.

### The CCG Casino's own computer

- [ ] After updating, the computer's screen is locked: the time, the table and its code, *PIN to unlock*. A table set up before 18.1 asks once for the owner's Foxy Account.
- [ ] Someone else's account and PIN: *Only the owner of this table can open it*.
- [ ] Unlocked: **AUTO**, **BE THE DEALER** then **NEXT** (with the next step's name), the five games, **TRIVIA MODE**, **<** topic **>**, **STOP MUSIC**, **VOL -/+**, **NEXT SONG**, **SPEAKERS**, **BETA**, **LOCK**, **UNLINK**. Every label whole.
- [ ] Leave it a minute: it locks by itself and, if you were the dealer, the table goes back to Auto.
- [ ] Locked, drop a .mid or .txt on it: *Unlock this table to add files.*

## FoxyOS 18 (18.0.0)

Update the Bank (Core and Vault) first, then every Cloud Server, then the Music Server, the App Server, Music Players and Pockets. Nothing in 18.0 was tried in a world before release: every line below is a first run.

### FoxyMusic+

- [ ] Music app → **Upload**: *FoxyMusic+: no limits* under the two buttons. Tap it: **$100 every 5 days**, the three perks, *Free: 10 songs a day, radios free, 2 uploads a day*, **Join for $100**.
- [ ] Join (OK, then the PIN): 100 charged, *Next charge day N*. Back on Upload: *Upload all you like*, *FoxyMusic+: yours*. An 11th song today plays.
- [ ] Subscriptions on the Pocket lists **FoxyMusic+** at 100. Cancel there: it still says FoxyMusic+ until its day, then it ends with a notification.
- [ ] With FoxyCloud+ already: the FoxyMusic+ page says FoxyCloud+ makes songs unlimited and this adds Offline Listening.
- [ ] Without 100 in the account: *FoxyMusic+ is $100 every 5 days*, nothing charged.

### The Music Server without the Bank

- [ ] Update the Cloud Servers, then the Music Server. On its screen the Bank line is OK, and existing FoxyOS 17 songs still play while they move over (watch the Library: they keep playing all the way through).
- [ ] Import a new song on the Music Server: it plays on a Music Player.
- [ ] Turn the **Bank Core** off. Within a minute the Music Server's Bank line goes red. A radio keeps playing on a Music Player; a library song plays and counts; the Music app on a Pocket that was signed in still lists the library and controls the player; an upload from the Music app goes in.
- [ ] Ask for a giveaway on a radio while the Bank is off: no giveaway clip plays. Turn the Bank back on: the giveaway comes at the next break and opens at the Bank.
- [ ] Restart a Music Player while the Bank is off: it still finds the Music Server.

### Offline Listening

- [ ] On a Music Player whose owner has FoxyMusic+, the Library has a **v** beside each song and a **Downloaded** button. Tap **v**: a progress bar, then *DOWNLOADED*. The song shows **\*** and is listed under Downloaded.
- [ ] Without FoxyMusic+ there is no **v**, and Downloaded is not offered.
- [ ] Turn the **Music Server** off. After a few seconds the Library says *The Music Server is off: songs kept here*. Tap a kept song: it plays, Now Playing says OFFLINE, and pause, next and the volume work from the player's screen.
- [ ] Turn the Music Server back on and play something from the Music app: the player switches to it.
- [ ] Cancel FoxyMusic+ and wait for its day: the player's kept songs are deleted (the Upload tab's *Offline Listening* line goes).
- [ ] Sign the player out: its kept songs go too.

### The Pocket Desktop

- [ ] Install the Pocket on an **Advanced Computer**. After the PIN it asks *Pocket Desktop*: choose **Desktop**. On a pocket computer it never asks, and Settings has no Pocket Desktop row.
- [ ] The desktop: name and balance at the top left, the app icons in columns from the left, the taskbar along the bottom with **Start**, the music and the clock.
- [ ] Open Settings: a window with **Phone, Apps, Account** down a sidebar. Open Friends too: two windows, two taskbar buttons. Tap the one behind: it comes forward. Drag a window by its title.
- [ ] A window's **_** minimises it (gone from the screen, its taskbar button dimmed); its taskbar button brings it back. **o** fills the screen and the app redraws to fit; **o** again puts it back. **x** closes it. Ctrl+T closes the window in front, and does nothing on the bare desktop.
- [ ] With Messages open behind another window, a message arriving still shows its badge or banner (windows behind keep running).
- [ ] Leave it alone for a minute: the lock screen covers everything, taskbar included. The PIN opens it, with the windows as they were.
- [ ] A call or a VerCode while a window is open: the banner is in that window, with Accept and Decline (or Paste).
- [ ] Start → **Search**, **Notifications** (a window with the notification centre), **Lock**, **Close Pocket** (asks first), **Phone layout** (the phone's Home Screen; Settings → Pocket Desktop brings the desktop back).
- [ ] Put a **speaker** beside the computer. The Music app lists *Your Name's Desktop* as a player. Play a song on it: it plays from that computer, the taskbar shows its title, **||** pauses and **>|** skips. Without a speaker, the taskbar shows what your Music Player is playing and controls it.

### Till Mode on the desktop

- [ ] On a **pocket computer**, Company → **Till mode** says it runs on the Pocket Desktop; Sell still sells.
- [ ] On the desktop, Company → Till mode → **Start till mode**: the till fills the whole screen, no taskbar. It never locks. Ctrl+T does nothing. **Exit** asks for the PIN, then the Company window is back as it was.
- [ ] Customer screens (colour monitors) still show the order and PAID.

### Setting up a Pocket, and the guide

- [ ] A new Pocket: **POCKET** on the hello screen, *Hello* changing language every second or so, dots along the bottom. **Get started**: a username, a PIN twice, then the colour, **Your number** (Get my number shows it; Later skips), **You're all set**, **Show me round**.
- [ ] The guide: a yellow bubble *Pages 1/6* pointing at **>**. Tapping an app does nothing; **>** goes on. Then **<**, Search (cancel it), Foxy (if it is on this page), **+** in the dock, and *Locking* with **Done**.
- [ ] **Skip** ends it at any step. Settings → Account → **How Pocket Works** starts it again on the Home Screen.
- [ ] Signing in with an existing account on a new Pocket: the colour, You're all set, and the guide (no number step).

### Downloads pop up

- [ ] App Browser → an app you do not have → **Get**: after the tick, the Home Screen, on the page where it landed, and its icon pops up (a dot, a bar, a little too big, then the icon). Updating an app you have does not.
- [ ] On the Pocket Desktop the same happens on the desktop, after the App Browser window closes.

## FoxyOS 17 (17.0.0)

Update the Bank (Core and Vault) first, then the App Server, the CCG Server, the Cloud Servers (five or more) and every CCG. Then set up one Music Server and a Music Player with Easy Deployment. Run the Beta 2 and Beta 3 sections below too: on 17.0 they are no longer a beta.

### Coming from 16.3.1

- [ ] An old CCG asks once: **CCG Casino** or **CCG Home**. Easy Deployment lists both, and `casino` and `music` find them.
- [ ] A Pocket gets FoxyCloud and Music by itself: *New apps are here*, naming both (and Yap! if it was missing).

### Icons

- [ ] Every Home Screen icon is on a coloured background, never white or black, in a light grey frame down both sides; a tile looks five cells wide, not six.
- [ ] The dock shows the same pictures, without the frame. An app opening shows its icon framed, on its colour.

### Phone numbers

- [ ] Messages has **Chats**, **Groups** and **Phone**. Without a number, **+ New chat** offers *Get a number*; **NOT NOW** leaves it. Government messages and VerCodes still arrive.
- [ ] **Phone → Get a number**: a number like `482-7316`, and *Today: Messages 0 / 40, Calls 0 / 10*.
- [ ] **Text a number** with a non-friend's number opens a chat with them. **Call a number** rings them through Urgent Contact.
- [ ] The 41st message of the day is refused: *That is all your messages for today. FoxyCloud+ has more*. Tomorrow (in-game) it is 40 again.
- [ ] Company app → a company → **Store → Get a phone number**. Calling it from another Pocket tells the owner who called, with their number.

### FoxyCloud+ tiers

- [ ] FoxyCloud → **Plus** shows two cards: **Tier 1** 25 MB 500, **Tier 2** 50 MB 1000. Tapping one shows its perks.
- [ ] Get Tier 1 (PIN): 500 charged, 25 MB, Messages shows 500 a day.
- [ ] Two days later, Tier 2: **Upgrade: $500 now**, charged 500, the next charge day unchanged; messages and calls unlimited.
- [ ] Tier 1 again: **Step down at renewal**, nothing charged; it says *Tier 1 from day N*, and on that day 500 is charged and it is Tier 1.

### The Music Server

- [ ] Easy Deployment → **Music Server**: it asks for the operator code once and shows **Status**, **Library**, **Radios**.
- [ ] Drop two `.dfpwm` songs, a short host clip, an ad and a giveaway clip on its **Library** tab: each asks title, artist, kind and credit, uploads with a bar, and is listed with its kind and length. The Cloud Servers' PIECES counts go up.
- [ ] **Radios → NEW RADIO**: a name, then the radio's page shows *Call* and its number. Put the songs in rotation (**Songs**), the host, the ad and the clip. Change its colour.
- [ ] Tap a track: rename it, change its kind, put it on a radio, **DELETE** it (it goes from the radio too).

### A Music Player

- [ ] Easy Deployment → **Music Player** on a computer with a speaker (and a monitor). Sign in with name and PIN, and name the player.
- [ ] **Library**: songs only (no hosts, ads or clips), each *by* who uploaded it. Tap one: it plays through the speaker, Now Playing shows it with a bar. `+` queues another, and it plays next.
- [ ] Pause and play resume where it was. **Next** moves on. Volume - and + change it within a few seconds.
- [ ] Without FoxyCloud+, the 11th song of the day stops it: *10 songs a day without FoxyCloud+. Radios are free*.
- [ ] **Radio**: the station in its colour; tap it and it plays, live, with the radio's name and number on Now Playing. Two players on the same radio play the same moment. Hosts talk between songs, ads every few songs; **SKIP** on the Music Server moves both on.
- [ ] **Upload**: drop a `.dfpwm` file on its screen, give it a title and artist: it is in the library, by you. The third upload of the day is refused without FoxyCloud+.
- [ ] The monitor shows the song, the radio's colour and number.

### Radio giveaways

- [ ] On the Music Server, a radio with a giveaway clip → **GIVEAWAY NOW**: after the current song the clip plays and the radio's page says *GIVEAWAY OPEN call ...*.
- [ ] Now Playing on the Music Player, its monitor and the Music app all show **GIVEAWAY! Call <number>** and the time left.
- [ ] Music app → **Call** (or Messages → Phone → Call a number): *A call is $50*, then *You're in!*. Call again: two entries, 100 paid.
- [ ] Calling the radio when no giveaway is on: *Foxy FM is not taking calls right now*, nothing charged.
- [ ] When it closes, one caller gets *You won on <radio>* and 100 to 500 in their account; Now Playing shows the winner for a few minutes.

### The Music app

- [ ] **Now**: your player at the top (tap to choose another), what it plays, the buttons. A player that is off says so.
- [ ] **Library** → a song plays on the chosen player. **Radio** → a station. **Upload** → From this Pocket (a `.dfpwm` in Downloads), dropped on the screen, and From FoxyCloud (a `.dfpwm` saved there): each is in the library, by you.

### CCG Casino music

- [ ] My Casino → a table → **Music** has **MIDI** and **DFPWM**. MIDI: a song on the console, and **From FoxyCloud** plays a `.mid` from your FoxyCloud that is not on the console.
- [ ] Restart the CCG Casino computer while a FoxyCloud song plays: it plays again by itself after the restart.
- [ ] **DFPWM → Songs** without FoxyCloud+: *Songs and radios on a CCG Casino need FoxyCloud+*. With it: the song plays on repeat, quieter while a game is on. **Radios**: a station, live.
- [ ] Cancel FoxyCloud+ and let it run out: when the song (or the radio's item) playing ends, the table stops, and My Casino shows *Cannot play: ... FoxyCloud+*.
- [ ] A CCG Casino still on 16.5.1: My Casino says *Update the CCG first* instead of failing quietly.

## FoxyOS 17 Beta 3 (16.5.2)

Update the Bank (Core and Vault) to 16.3 and set up two or more Cloud Servers first (see FoxyOS 16.3). Then sign up the Pockets, the CCG Server and the CCG Casinos to Beta Updates.

### FoxyCloud

- [ ] A signed-up Pocket gets FoxyCloud by itself: *FoxyCloud is here* (*New apps are here* if Yap! came with it). Its tile is a white cloud on light blue.
- [ ] FoxyCloud opens with its cloud animation on Files: *0 files*, *0 B of 100 KB*.
- [ ] **+ Add → New note**: name it, **+ Line** twice, **Save**. It is listed. On a second Pocket signed in to the same account, the same note opens.
- [ ] Open the note and tap a line to change it (empty removes it). **Save** makes it version 2.
- [ ] **+ Add → Drop files**, then drag a .mid and a .txt from your computer onto the Pocket's screen. Both upload with a bar; brackets in a name become underscores. Opening the .mid says to play it on a CCG Casino.
- [ ] **Share** a file: a six-letter code. On another account, **+ Add → Open a share code** shows it read-only and offers to keep a copy. **Unshare**: the code stops working.
- [ ] **Save here** puts the file in the Pocket's `/downloads`. **+ Add → From this Pocket** uploads it again and offers to replace the one with that name.
- [ ] **Delete** a file: it is gone on every device, and within a few seconds the Cloud Servers' PIECES count drops.
- [ ] A file that would go over 100 KB is refused: *FoxyCloud+ has more room*.
- [ ] With every Cloud Server stopped, Files says *No Cloud Server is running*, and opening a file says so rather than crashing.

### FoxyCloud+

- [ ] **Plus → Get FoxyCloud+**, PIN: 500 is charged, sparkles, *500 KB is yours*. The storage bar turns yellow.
- [ ] Foxy Cash to a friend costs no fee.
- [ ] Settings → Subscriptions lists FoxyCloud+, *every 5 days*. **Cancel** in the Plus tab: *Ends day N*. **Keep FoxyCloud+** resumes it without a charge.
- [ ] **Account**: changing the name and the PIN works, with the PIN.

### Casino music from FoxyCloud

- [ ] My Casino → a table → **Music → FoxyCloud** lists your MIDI files. One plays on the casino's speakers within a few seconds. Nothing is added to the casino's music folder.

### Icons and Icon Creator

- [ ] Every Home Screen tile and dock slot shows a pixel icon, not a letter; an app opens on its icon.
- [ ] Settings → Dev Mode → publish an app → **Paint**: tap and drag pixels, pick colours, **Fill**, **Done**. Install it on another Pocket: its tile and its App Browser page show that icon.

### Subscriptions every few days

- [ ] Company app → Products → **+ Add**, Subscription, **Every 5 days**. It is listed as *Till, every 5 days*; **How often** changes it.
- [ ] Sell it at the till: the customer screen says *PAID EVERY 5 DAYS*; the customer's Subscriptions shows *every 5 days*, next charged five days later.

### FoxyCloud+ first at events

- [ ] Event Kiosk → an event → **SALE** → *FoxyCloud+ first?* **YES**, a day and time before the presale. The event page shows *FOXYCLOUD+ DAY ...*.
- [ ] A FoxyCloud+ member sees *FOXYCLOUD+ DAY ...* on the event in Tickets, and once it opens *OPEN FOR FOXYCLOUD+* and **Join, FoxyCloud+ early**. Somebody without it sees *FoxyCloud+ members first*.

## FoxyOS 17 Beta 2 (16.5.1)

Only devices signed up to Beta Updates get this. Sign up the **CCG Server** (its Server tab), each **CCG** (Home Mode settings, **BETA**) and the Pockets that will play. The Bank stays on the release, which must be 16.2.

### Casino money (new in Beta 2)

- [ ] My Casino → **CASINO MONEY** lists your company with its casino balance. A table set up in Beta 1 is linked once you open My Casino.
- [ ] A player loses a bet: the balance goes up by it. A player wins: it goes down.
- [ ] A win bigger than the balance: it shows **LOAN $...** in red and you get a *Casino loan* notification. Players' losses bring it back up; at zero, *Casino loan repaid*.
- [ ] **PUT IN** moves money from your account with your PIN. **TAKE OUT** takes profit to your account, but not money a round being played could still need.
- [ ] As the owner, betting at your own table is refused: *You cannot bet at your own casino*.
- [ ] Deep in debt, a big bet (a large Number at Roulette) is refused: *This table cannot cover a bet that size right now*; a smaller one goes through. You need a company (Company app) to own a CCG Casino; attach speakers to a CCG Casino for sound.

### The split

- [ ] A CCG that updates shows **CCG IS TWO NOW** with **CCG CASINO** and **CCG HOME**. **CCG HOME** confirms, restarts, and is Home Mode as before (pair, play Snake, Game Browser).
- [ ] Another CCG: **CCG CASINO** confirms and restarts into the CCG Casino setup.

### Setting up a CCG Casino

- [ ] The monitor says *SET ME UP ON THE COMPUTER*. On the computer's own screen: **SIGN IN WITH FOXY**, name and PIN, pick a company, name it (*Table 1*).
- [ ] The monitor shows the name in the top left, and the game wheel spinning. Tapping the monitor does nothing.
- [ ] The computer's screen shows the code, *CCG Server Connected*, speakers and songs; **SPEAKERS** plays a jingle.

### Playing (Pocket: CCG → Bet → Sit at a table)

- [ ] PIN, then the code from the monitor and a name. The Pocket follows the table: the wheel, then *Bets close in ...*.
- [ ] **Roulette**: **BET** opens the slip: Number (type it), Red, Black, Odd, Even, 1-18, 19-36, dozens, columns; up to eight. **PLACE BETS**. The monitor's pockets spin and slow under the ball; the Pocket shows the result card and the winners.
- [ ] **Heads or Tails**: pick a side; the coin turns over and lands.
- [ ] **Blackjack**: cards come one at a time on both screens. **HIT**, **STAND**, **DOUBLE** (only on two cards); 21 pays, a blackjack pays 3 to 2, a tie gives the stake back. Not acting in 20s stands.
- [ ] **Poker**: two cards each; **RAISE** (doubles the stake), **CHECK** or **FOLD**; the flop, turn and river come in; the dealer's cards turn over at the showdown with the hands named.
- [ ] After each result the next game starts by itself (Auto: the wheel). **LEAVE** leaves; you cannot leave a round you have money in.
- [ ] Bet Wallet: wins held a day, ties back at once, losses gone.

### My Casino (Pocket: CCG → My Casino, as the company's owner)

- [ ] Your tables, with their game and how many are playing; another company's are not there.
- [ ] **AUTO: ON/OFF**. With Auto off the table keeps playing the same game; a game button sets the next game.
- [ ] **BE THE DEALER**: the monitor says *DEALER <you>*; the wheel waits for **Pick the game**; the big button reads **SPIN** / **FLIP** / **DEAL**, then **DEALER'S TURN**, **FLOP**, **TURN**, **RIVER**, **SHOWDOWN**, **NEXT GAME**. **< Back** lets go; after a minute without the page open, the computer takes over.
- [ ] **RENAME** changes the name on the monitor.

### Music

- [ ] Drag a .mid file onto the CCG Casino computer's screen: *Added ...*. My Casino → **MUSIC** lists it; tap it to play through the speakers. **VOL-/VOL+**, **NEXT**, **STOP**.
- [ ] The music is quieter while a game is on, louder on the wheel.
## FoxyOS 16.3.1 (16.3.1)

- [ ] Each Cloud Server updates itself to 16.3.1. Its FREE card is about 180 KB less than before: the room it keeps to update itself.

## FoxyOS 16.3 (16.3.0)

Update the Bank (Core and Vault) first. The FoxyCloud app is in the FoxyOS 17 beta; this checks the servers and the Bank under it.

- [ ] The Bank and its Vault update to 16.3.0 by themselves and start normally.
- [ ] Easy Deployment lists **Cloud Server** (search *cloud*). Install it on five computers with modems. Each asks for the operator code once, then shows *SERVER CS1* (to CS5) and *BANK OK at …*.
- [ ] A wrong operator code is refused, and the Cloud Server asks again.
- [ ] The Vault's Status tab shows *CLOUD 5 servers online* and the free space.
- [ ] Stop one Cloud Server: within a minute the Vault counts one fewer.
- [ ] Existing daily till subscriptions still charge once a day; Pocket → Subscriptions shows *a day*.
- [ ] Foxy Cash to a friend still costs 2% without FoxyCloud+.

## FoxyOS 16.2 (16.2.0)

Bank only; FoxyOS 17's CCG Casino uses it (see its beta section).

- [ ] The Bank and its Vault update to 16.2.0 by themselves and start normally.
- [ ] Bet still works as in 16.0.

## FoxyOS 16.1 (16.1.0)

Bank only; the CCG Casino that uses it is FoxyOS 17.

- [ ] The Bank and its Vault update to 16.1.0 by themselves and start normally.
- [ ] Bet still works as in 16.0: join a lobby, wager, win (held a day) or lose.

## FoxyOS 16 (16.0.0)

Update the Bank (Core and Vault), the App Server and the CCG Server first. A Pocket on a beta takes 16.0.0 by itself.

### Bet lobbies

- [ ] A CCG starts Heads or Tails. Two Pockets join from CCG → Bet with its code and wager. After the result each Pocket shows **LEAVE** and **NEXT GAME**, and *Same code: …*.
- [ ] **NEXT GAME** on the CCG opens round 2 in the same lobby: header *ROUND 2 // SAME CODE*, both players listed, neither ready. The Pockets ask for a pick and a wager again without typing the code.
- [ ] **OTHER GAME** on the CCG switches round 2 to Race or Survivor, same code. Survivor with more than 8 in the lobby says it takes 8.
- [ ] With one player ready and one still picking, **START** works: *1/2 READY // REST SIT OUT*. The one still picking is told *You're in the next one* when they wager.
- [ ] A third Pocket joins mid-round: it waits (*YOU'RE IN THE NEXT ONE*) and plays the next round.
- [ ] **LEAVE** on a Pocket after a result takes it out; the CCG's list drops it.
- [ ] **CLOSE** on the CCG's result ends the lobby: Pockets say *LOBBY CLOSED*. A new lobby from the same CCG has the same code.
- [ ] Auto Mode: rounds keep coming in one lobby under one code; ROTATE ALL GAMES changes the game each round, not the code.
- [ ] Bet Wallets add up after a few rounds: wins held, losses gone, refunds back.

### From the betas

Two Pockets that are friends with each other make this easiest.

### Getting it

- [ ] The start-up ends on *Powered by FoxyOS 16*. Settings → Beta says *No beta right now*.
- [ ] After the restart a banner says *Yap! is here*, and Yap! (a cyan **Y**) is on the Home Screen. In the App Browser it says *Foxy*.

### Calls

- [ ] **The Beta 1 crash:** a call coming in no longer stops the Pocket.
- [ ] Pocket A calls Pocket B (Friends → Urgent) while B is in another app: a banner slides down at the top of B's screen, theme-coloured border, the caller's name with moving dots, *Urgent Contact*, **Accept** and **Decline**.
- [ ] B can keep using the app under it: scrolling, typing, tapping buttons outside the banner all work.
- [ ] **Decline**: the banner goes, A sees *Declined*. **Accept**: the call opens on B.
- [ ] A cancels before B answers: the banner goes by itself within a few seconds.
- [ ] An app's call (the Urgent Contact API) says *Calling on <app>*.

### Messages

- [ ] **Messages** is on the Home Screen with an unread badge; Friends' badge is friend requests only.
- [ ] A chat: your messages on the right in your theme colour, theirs on the left in grey; in a group, the sender's name over theirs. **^** and **v** scroll.
- [ ] Messages from the other Pocket appear within about half a second.
- [ ] The **$** button slides a keypad up from the bottom over the chat. Type an amount (or use the keyboard), **Request**: a yellow bubble *Asks for $5* appears.
- [ ] On the other Pocket that bubble has **Pay** and **No**. **Pay** asks for the PIN, pays, and both sides see it turn green *Paid*, plus a green *paid $5* bubble. **No** turns it grey *Declined*.
- [ ] **Send** in the tab asks for the PIN and sends; in a group it asks who first.
- [ ] A Government chat's tab says *Only the state sends here*; its demands still show **Pay**.
- [ ] Messages has **Chats** and **Groups** tabs. **+ New group** on Groups picks friends and makes one; groups are only on Groups, one-to-one chats only on Chats.
- [ ] Friends has **Friends** and **Urgent** only, no Chats.

### VerCode

- [ ] Open Yap! for the first time: after signing in with Foxy it asks you to sign up. **Send my code**: a banner drops at the top, *Foxy* and a 6 digit code, *Yap! code*, with **Paste** and **Close**.
- [ ] **Paste** fills the code box; **OK** signs you up (*Welcome to Yap!*). Opening Yap! again does not ask again.
- [ ] Messages → Chats has a chat from *Foxy* with the code in it, and no box to reply: *Codes only. No replies*.
- [ ] A wrong code says *Not that code*; after three wrong ones the app stops asking until you tap Send again.

### Yap!

- [ ] Opening it: three dots, then a bubble with *Yap!* typed in, *by Foxy* under it.
- [ ] **Feed**: **+ Yap** posts (the yap rises off the screen, *Yapped!*). Cards slide in from the right; friends' yaps (green edge) come before everybody else's.
- [ ] Open a yap: **Like** (a heart pops), **Reply**, and **Delete** on your own.
- [ ] **Chat** asks for your PIN once per opening (a padlock opens), then lists friends. **Say** sends; it slides in. The friend gets a notification if they allowed Yap!. **Call** rings them.
- [ ] Remove Yap! (Settings → Apps), sign out and in: it does not come back.

### Yap Map

- [ ] **Map**: rings go out, then friends who use Yap! drop in. One whose Pocket is near the GPS Anchors shows *x y z* and how far away; one out of range says *Not in a zone*. A friend without Yap! is not listed.
- [ ] *You* at the top shows your own coordinates, or *Not in a zone*.
- [ ] **Hide me** asks first; afterwards your friends do not see you, and your row says *You (hidden)*. **Show me** puts you back.
## FoxyOS 15.2 (15.2.0)

- [ ] Settings → Updates shows **Prioritize Updates On**; tapping it turns it off and back.
- [ ] On a Pocket nearly full of apps, a release that would not fit installs anyway: some apps disappear from the Home Screen while it downloads.
- [ ] After the restart, the apps come back by themselves (a banner says which), with what they had saved. Settings → Updates says how many are still waiting if some did not fit.
- [ ] With Prioritize Updates off, the same Pocket says it needs more free space instead, and keeps every app.

## FoxyOS 15.1 (15.1.0)

- [ ] Every server's Server tab has **BETA UPDATES** (the Vault has none: it follows its Core). It opens Beta Updates: *Not signed up*, *Running v15.1.0*, **SIGN UP** and **BACK**.
- [ ] On the Bank, the screen warns that *a beta here is a beta for everybody*.
- [ ] **SIGN UP** asks first, then shows *Signed up*; the Server tab button reads **BETA: ON**.
- [ ] Event Kiosk: **BETA** beside CREATE EVENT. Delivery Terminal: **BETA UPDATES** on Setup. Border Controller: on Owner, behind the owner PIN. Admin Terminal: on System. CCG: **BETA** in the bottom row of Home Mode settings.
- [ ] Once a beta is out, a signed-up server or kiosk installs it by itself within a minute or so; one that is not signed up stays on 15.1.
- [ ] A signed-up Bank takes the beta and its Vault follows within a few minutes.
- [ ] **LEAVE** on a device running a beta says it keeps the beta until the full release.

## FoxyOS 15 (15.0.0)

Update the Bank (Core and Vault) and the App Server first. The App Server takes the old Shop Apps out of its catalogue when it starts.

### On the Pocket

- [ ] The start-up ends on *Powered by FoxyOS 15.0.0*. (On a beta it says *FoxyOS 15 Beta*.)
- [ ] Settings → Beta says *No beta right now*.

### Banners

- [ ] Something that works (a payment, *Signed up*): a banner opens from a line across the middle, **green** border and words, over the screen that was there.
- [ ] Something that does not (a wrong PIN, *No such shop*): the same, **red**. Warnings and plain information are red too.
- [ ] Long messages fit inside the banner on a Pocket, and on a 51x19 computer.

### Foxy

- [ ] Opening Foxy shows the Bank at once: no FOXY wordmark first, and no opening animation from the Pocket.
- [ ] The card drops in from under the header, settles in about two seconds, then sits still.
- [ ] Security, then back to Bank: no drop. Close Foxy and open it again: it drops again.

### App Browser

- [ ] The front page: a search bar, **LATEST** and **TRENDING** carousels (up to five each, with dots), **Explore** at the bottom.
- [ ] The carousels turn by themselves, taking turns, every few seconds; **<** and **>** turn them by hand; tapping a card opens that app.
- [ ] Explore lists every app, A to Z, four a page, with search. Back returns to the front page.
- [ ] No Shop Apps anywhere in it.
- [ ] Searching *apps* from the Home Screen still works.

### Shop Websites

- [ ] Company → a company → Store → **Put it on the web**: choose an address (pre-filled from the company name), and it shows *YOUR ADDRESS foxyshopping.shop*. A closed store is refused.
- [ ] A second store cannot take the same address.
- [ ] Internet → Go to: the keyboard has a full stop; typing *foxyshopping.shop* opens the store's own front door, the address where the tagline was.
- [ ] The same on a Pocket without Shop installed: it opens, and nothing new is on the Pocket afterwards (Settings → Storage).
- [ ] A closed store, or an address nobody has, says so in a red banner.
- [ ] A Pocket that had a Shop App installed loses it at sign-in, with a green banner, and the store's address (if it has one) is in Internet → Saved.
- [ ] The App Browser lists no Shop Apps, and a Company app from before 15 is told *Shop Apps are Shop Websites now*.
- [ ] **Open it** on the Shop Website page opens the store; **Take it down** frees the address.

## FoxyOS 14.1 (14.1.0)

- [ ] Settings on a Pocket has four tabs: Phone, Apps, **Beta**, Me. Beta shows *Not signed up*, this Pocket's release, and *No beta right now* until one is out.
- [ ] **Sign up** asks first, then says *Signed up*; the tab shows *You are signed up* and a **Leave Beta Updates** button.
- [ ] Once a beta is published, the tab names it (*FoxyOS 15 Beta*, version 14.5.0) with **Get FoxyOS 15 Beta**; within half a minute a signed-up Pocket also asks about it by itself — even with automatic updates on.
- [ ] A Pocket that is not signed up never offers the beta, and the Bank, App Server and every other device stay on 14.1.
- [ ] **Leave Beta Updates** on a Pocket running a beta says it keeps the beta until the full release.
- [ ] Searching *Beta* on the Home Screen finds Beta Updates.

## FoxyOS 14 (14.0.0)

Update the Bank Server (Core and Vault) and the App Server first: INVT and Shop Apps live on the Bank, and the apps come from the App Server.

### The Pocket's circles

- [ ] Restart a Pocket: the theme colour opens from the middle until it covers the screen, then black opens over it, three times; **POCKET** appears on black, then *Powered by FoxyOS 14.0.0*.
- [ ] Change the main colour in Settings and restart: the circles are the new colour.
- [ ] Publish the next release after this one: the Pocket downloads under the circles with a thin bar along the bottom, asks under **POCKET**, and **Install** plays the circles for about fifteen seconds before restarting.
- [ ] Easy Deployment installing the Pocket on a new computer shows the circles; installing anything else still shows FOXY.

### Till mode

- [ ] Open Company: the front page has **Companies**, **Till mode** and **Delivery** tabs. **Till mode → Start till mode** opens the till full screen with **TILL MODE** at the top and no tabs.
- [ ] Leave it untouched for three minutes: it does not lock.
- [ ] **Exit** with a wrong PIN stays; with the right PIN it leaves. Ctrl+T on a computer's keyboard asks for the PIN too.
- [ ] Search **Till mode** on the Home Screen: it opens straight into it. A company's **Sell → More → Till mode** does too.

### INVT

- [ ] INVT is in the App Browser, by **Foxy**. Opening it plays the envelope, then asks to sign in with Foxy.
- [ ] **+ New event**: a ticket rises; fill in the title, when, about, spots, a price of 0, and make it **Private**. **Send it out** stamps it.
- [ ] **Invite → A friend** lists your friends; pick one. **Invite → By FoxMail address** with somebody's address: they get a mail from your address.
- [ ] On the invited person's Pocket: the event is in their feed; **Join, free** with 3 tickets. The ticket at the top of the feed says 3; tapping it pulls the drawer down with all three and their codes.
- [ ] A friend who was not invited never sees the private event. A public event with a price shows for everybody; buying asks for the PIN and pays the host.
- [ ] Eleven tickets on one account is refused. A full event says **Full**.
- [ ] The host's **Guests** lists who is coming; **Check in** takes a code once.
- [ ] **Cancel it** on a paid event refunds everybody; with too little in the host's account it refuses and nothing moves.

### Shop Apps

- [ ] On an open store's page in the Company app, **Make a Shop App** with a name and a line. Within a minute it is in the App Browser under the company's name.
- [ ] Install it: it opens on the store's front door in the store's colours; **Shop now** lists its products and checks out as Shop does.
- [ ] **Take it down**: it leaves the App Browser within a minute.

## FoxyOS 13 (13.0.0)

Update the Bank Server (Core and Vault) and the App Server first: the till and the queue live on the Bank, and the Company app comes from the App Server.

### The till

- [ ] On a Pocket: Company → a company → **Sell** opens first. Add products on **Products**, star one; **Favs** shows it, **Items** the rest, **Daily** subscriptions.
- [ ] Tap products: **Bag** counts them, **Charge** shows the total. **Bag** lets you take one back out.
- [ ] **Charge → Foxy Pay** with another player standing near and GPS anchors up: their Pocket gets the offer; paying shows **PAID** at the till. The owner's own Pocket is never asked, even standing right there.
- [ ] **Charge → Pay code**: the code shows; **Cancel code** charges nothing. A Revolution or BuckApp account can pay one.
- [ ] **Find**: the nearest other player is asked; once they say yes the header says *For <name>* and **Charge** sends them the basket. Switching tabs lets them go.
- [ ] **More → Verify a MyID** checks a confirmed code. **More → Custom amount** adds an amount, once or daily.
- [ ] On an Advanced Computer running the Pocket, the till shows a receipt column and product tiles. Attach a colour monitor and use **More → Customer screens**: it shows the welcome, the order as it is rung up, the Foxy Pay or code screen, and **PAID**. Tapping the monitor never presses anything on the till.
- [ ] Search **Point of Sale** on the Home Screen: it opens straight onto the till.

### The Service Kiosk

- [ ] An old kiosk updates and shows *The Service Kiosk has merged with the Company app in the Pocket* with **DOWNLOAD POCKET**; its customer monitor says the till moved.
- [ ] An unlinked kiosk with money on it shows **WITHDRAW $… FIRST**: the code typed into Foxy pays it out.
- [ ] **DOWNLOAD POCKET**: the computer installs the Pocket and restarts into it. Apps that were in the kiosk's Dev Mode are in `/apps`.
- [ ] Easy Deployment no longer lists the Service Kiosk; searching `shop` finds the Pocket.
- [ ] Settings → Apps → **Dev Mode**: become a developer with the PIN, publish a file from `/apps` as an app, then again (it updates rather than duplicating).

### Events and the queue

- [ ] At the Event Kiosk, create an event with tickets on sale **LATER**, a limit of 2. Its card on a Pocket says **ON SALE DAY … …**; the event page offers **Join the waiting room**.
- [ ] Two or three Pockets in the waiting room when the sale opens get places in a random order; one that joins afterwards is behind them.
- [ ] With more people than turns: the screen counts people ahead, then **Your turn** with a two-minute countdown. Pick tickets, pay with the PIN: **You're going!**, and the tickets are in My tickets.
- [ ] Buying past the limit is refused. A turn left to run out passes to the next person. Leaving the queue screen for half a minute loses the place.
- [ ] **PRESALE** on the event: set a time before the sale, **+ INVITE** one person by FoxMail address and one by name. The first gets the invitation in FoxMail from the organizer; both get a notification. Only they can buy during the presale; others wait for the general sale.
- [ ] Taking an invite back removes their presale place. **REMOVE PRESALE** puts everybody on the general sale.

### Opening apps

- [ ] Every built-in app opens with a different motion from its icon, then its name, in about half a second. Foxy, FoxMail, Shop, Company and Internet each have their own too.

## FoxyOS 12 (12.1.0)

Update the Bank Server (Core and Vault) first: MyID lives on the Bank.

### FoxyOS and the Pocket

- [ ] Restart each kind of device: its boot screen names the device and **FoxyOS 12**. The phone starts spelling **POCKET**, then holds **FoxyOS 12**.
- [ ] The Pocket's header mark reads **Pocket** and a tap on it goes home. Settings → Account has **How Pocket Works** and **Close Pocket**.
- [ ] Easy Deployment's first screen shows the big **POCKET** wordmark and **INSTALL POCKET**; search's back button reads **^ POCKET**.
- [ ] Nothing a person reads says PUMPE, Customs or territory. (Protocol names, `/pumpe` and file names still do, on purpose.)

### MyID and the Digital ID

- [ ] The Home Screen has **MyID** and no Tax or Customs. A dock favourite or QuickAction that opened Tax or Customs opens MyID.
- [ ] MyID → ID: **Get a Digital ID** with a name and the PIN. It shows **Waiting for the government**.
- [ ] Try to apply for a visa: the Bank refuses until the ID is confirmed.
- [ ] Admin Terminal → People → **DIGITAL IDS**: the request is listed with its code. **REFUSE** with a reason: the Pocket is told, and **Ask again** keeps the same code. **CONFIRM**: the Pocket is told the code, and the ID tab shows **Confirmed, day N** and **Show my MyID Code**.
- [ ] MyID → Tax files the period's declaration and pays a tax demand. Foxy's demand row says to pay it in MyID.
- [ ] MyID → Countries creates a country and manages citizens, applications and Free Roam as Customs did.

### The MyID Verifier

- [ ] Service Kiosk → Kiosk → **MYID VERIFIER**: type the confirmed code in lower case without dashes. It answers **VALID** and the name.
- [ ] A pending, refused or made-up code answers **NOT VALID** with the reason and no name.
- [ ] Five made-up codes in a row: the sixth check says to try later; a minute later it works.
- [ ] The Event Kiosk's door has the verifier too, signed in as the organizer.

### The update screen

- [ ] Publish the next release after this one. A Pocket shows **FOXY** blinking with a thin bar filling along the bottom, then slides up into the version, what it is, **Install** and **Cancel & Delete**.
- [ ] **Cancel & Delete**: the phone carries on as it was, no staged files are left, and it asks again after a restart. **Install**: it restarts on the new release.
- [ ] A kiosk or server updates under the same FOXY screen without asking. Easy Deployment installs a program under it.

## 12.0 Final (12.0.0)

### CCG console and the Game Browser

- [ ] A console that showed "CCG COULD NOT START" before this update starts on a menu with **HOME MODE** and **BET PLAY**, and says whether it found the CCG Server and the Bank. A brand-new console asks for its colour and Home PIN first.
- [ ] With the CCG Server off, **BET PLAY** says what is missing and **HOME MODE** still works.
- [ ] Pair a PUMPE in Home Mode, open **Game Browser** on the phone, **Get it** on Brick Breaker. It appears on the console beside the four; play it (A launches the ball); remove it again.
- [ ] Publish a small game from Dev Mode on a Service Kiosk as **GAME**; it shows in the Game Browser and not in the PUMPE's App Browser. Publish an app as **APP**: the reverse.

### Tabs

- [ ] No app, kiosk, terminal or server shows **More**. FoxMail has Me on the bar; Company has Items, Store, Deals, with **Pickup points** on the Store tab; Settings has Close PUMPE on Account.
- [ ] Service Kiosk **Kiosk** tab, Delivery Terminal **Setup** tab, Admin Terminal **System** tab, Event Kiosk's Home: each control that used to be in More is there and works.
- [ ] Foxy's bank list shows most of its buttons without scrolling.

### Apps update themselves

- [ ] With the App Server on this release, open a PUMPE that had Foxy and Shop from before: within a few seconds on the Home Screen a banner says they were updated, and their data (Shop places, Internet bookmarks) is still there.

### Pickup points

- [ ] The counter has **Collect**, **Store** and **Me** tabs and a **STAFF** button. Codes still collect and deliver.
- [ ] Put the company on a sale in the Company app's **Deals**: the counter's Store shows the sale price. Buy with **I HAVE A DISCOUNT CODE** and a code: it charges the discounted price, and the code's uses go up.
- [ ] **Me**: type your name; your PUMPE asks *Is this you?*; say yes with your PIN. Take a parcel that has arrived; make one on its way **ready**, and when it arrives its code opens it without asking. Walk away for a minute: the counter signs you out.
- [ ] Type somebody else's name: their phone asks; a second try within a minute is refused.

### New world and the guide

- [ ] On a fresh computer with a modem and no Bank on the network, Easy Deployment opens on **Welcome to Foxy**. **GET THE BANK SERVER** asks for the code and installs the Bank. With a Bank running, it opens on the PUMPE as before.
- [ ] Create a new account: the guide is three steps with no Skip and ends on **Welcome to Foxy**.

## 12.0 Part 1 (11.9.1)

### The Vault updates

- [ ] After the Bank takes 11.9.1, open its **Server** tab. If the Vault is still behind, **UPDATE VAULT** is next to **RE-PAIR** and Status says why. Press it and watch the steps; the Vault restarts on 11.9.1 and the button goes away.
- [ ] If it says the Vault's disk is full: on the Vault, hold Ctrl+T, `delete /updates`, `reboot`, then **UPDATE VAULT** again. Report what it said either way.

### The new look

- [ ] On a PUMPE: it starts on its lock screen with the big clock; the PIN opens it. Settings → Main colour changes it everywhere, and it is kept after a restart.
- [ ] In every app, the tabs float above the bottom row with More at the end. More's search finds a page as you type, and Backspace on an empty search goes back.
- [ ] On each kiosk and terminal (Service Kiosk, Delivery Terminal, Event Kiosk, Border Controller, Admin Terminal) walk the three tabs and More, and change the main colour from More (the Border Controller asks for the owner's PIN).
- [ ] On each server walk Status, Activity and Server; STOP asks before it stops.
- [ ] The Service Kiosk keeps a half-rung-up cart when you visit Products and come back to Sell.

### CCG Home Mode

- [ ] A running console asks for a Home PIN on its first start after updating (unless it is in Auto Mode). Set one.
- [ ] Press **HOME MODE**, enter the PIN, and pair a PUMPE with **CCG → Home** and the six digits. Play all four games; beat a score and see **NEW BEST!** on the console and the best on the phone.
- [ ] A second PUMPE cannot pair while the first is paired. **Unpair**, and the console shows a new code.
- [ ] With the CCG Server off, the console still offers Home Mode.
- [ ] Bet Play still works from **CCG → Bet**. A dock favourite that was Bet is CCG now.

### Shop discounts

- [ ] In the Company app: the company → More → **Discounts**. Put on a 10% sale and free delivery over an amount, and add a code (20% off) and a free-delivery code with 1 use.
- [ ] In the Shop app the store shows the sale. Checkout shows the sale, then the code, then delivery; the total charged is what it showed.
- [ ] A wrong code says so and nothing is charged. A used-up code is refused.
- [ ] A 100% + free-delivery code orders for free: no bank is asked, nothing moves, and the order is delivered like any other.

### Fixes

- [ ] Apply for a visa to a territory: its owner gets **New visa request**.
- [ ] Open a Revolution account: it offers to bring money over instead of closing.

## 12.0 Pre (11.9.0)

### Every Bank updates and comes back

- [ ] Watch the Bank update itself to 11.9.0: it restarts into its own dashboard, balances intact, with its own government key. Do this on the Bank that was handing out the wrong program — that is the one this was written for.
- [ ] After it has updated, set up a new PUMPE with Easy Deployment and confirm it restarts as a PUMPE.
- [ ] On every device that turned into a Bank: `delete /startup.lua`, `delete /pumpe`, `wget` Easy Deployment again, `reboot`, install. Confirm it becomes what was picked.
- [ ] Leave a PUMPE, a kiosk and a Delivery Terminal in Pickup mode on 11.2 and restart them: each installs 11.9.0 on the way up and starts again as itself. The counter never shows the shell.

## 11.2

### A full Bank comes back

- [ ] On a Bank that will not start for lack of space: `delete /updates`, `reboot`. Confirm Easy Deployment installs 11.2 on the way up and the Bank reaches its dashboard.
- [ ] If it still cannot start, run `wget run https://raw.githubusercontent.com/totallyrat/computercraftbank/main/tools/bank_rescue.lua`, confirm it reports the space it freed, `reboot`, and check a few balances are exactly what they were.

### History on the Vault

- [ ] After the first start of 11.2, open Foxy → Activity on a PUMPE with history: the newest transactions are there. Open Notifications: the newest are there, unread ones still unread.
- [ ] Watch the Core's dashboard: any RECORDS WAITING count falls to nothing once the Vault has updated to 11.2 over the cable.
- [ ] Unplug the pair cable, send some money, and confirm Activity and the notification still show on the phone. Plug it back in and confirm the waiting count clears.
- [ ] Open a tax period, send an account some money, and confirm its declaration counts that income.
- [ ] On the Core, check `/updates` does not exist and install a PUMPE through Easy Deployment: it installs, and `/updates` still does not exist.

## 11.1

### App Browser

- [ ] On an App Server that has been running since before 11.0, let it take 11.1. Within a minute or so of restarting it should restart once more by itself (it is fetching what it was missing). Confirm the App Browser then lists **FoxMail** and **Company**, both by PUMPE, alongside Shop, Internet and the rest.
- [ ] Install **Company** from the App Browser on a PUMPE.

### Pickup points

- [ ] A pickup point still on 11.0: type any code and confirm it says it needs its update. Leave Pickup mode with the staff PIN, let the board update, and start Pickup mode again.
- [ ] Order to the pickup point. On the Delivery Terminal, open the order and confirm it shows a **Delivery code**; in the Company app's **Delivery** tab, confirm it only appears once the order is at **Out for delivery**, with the same code.
- [ ] At the counter, **ENTER CODE** with the delivery code, put the parcel in the pickup chest, **STOCKED**. Confirm the buyer gets their code and STAFF has no STOCK A PARCEL any more.
- [ ] Type the buyer's code. Confirm the buyer's PUMPE shows **Is this you?** over whatever app is open, and nothing comes out yet. Answer **It's me** with the PIN and confirm the parcel comes out within a few seconds.
- [ ] Again with another order: answer **Not me**. Confirm the counter says not confirmed, the buyer is told a new code, and the old code no longer works.
- [ ] Again, and ignore the question. After two minutes the counter gives up and nothing comes out.
- [ ] In Foxy's **Security** tab, pre-confirm a parcel with the PIN. Confirm its code now opens it straight away with no question, and that after taking it back (tap it again) the question returns.
- [ ] Leave a pickup point alone for a minute with a newer release published, and confirm it shows **UPDATING, ONE MOMENT**, restarts, and comes back to the counter still locked.

### Selling at a pickup point

- [ ] In the Company app → the company → **Points**, open the point, confirm **Open the store here** refuses with nothing on sale, add something (pick a product, type e.g. `apple`, how many a sale, a price), and open it.
- [ ] At the counter, STAFF → **RESTOCK STORE** with apples in the pickup chest; confirm they go into a locker that already holds something rather than an empty one.
- [ ] Confirm **STORE: BUY NOW** appears on the counter within twenty seconds, lists the offer and how many are left, and a locker holding a parcel is not counted.
- [ ] Buy with **Foxy Pay** (GPS anchors needed): confirm the PUMPE is asked to pay, the items come out into the pickup chest with the redstone pulse, and the owner is notified of the sale.
- [ ] Buy with **ANOTHER BANK: CODE** from Revolution and confirm the same.
- [ ] Take items out of the stock locker by hand while a customer is paying, and confirm the counter says how many came out and the owner gets **Pickup sale came up short** with who is owed what.

### The Company app

- [ ] **+ Start a company**, add a product, rename it, change its price, favourite it, put it in the Shop app. Confirm the company's Service Kiosk shows the same products.
- [ ] On **Store**, open the store, change the colour, tagline, fee, cancelling and returns; confirm the Shop app reflects each.
- [ ] In **Delivery**, open a home delivery on the way: confirm the coordinates, the distance and direction (with GPS), and that **Delivered** with a note marks it done for the buyer.
- [ ] Sign in as somebody who owns no company and confirm the Company app lists nothing and Delivery says to start a company first.

## 11.0

### Cancelling and returns

- [ ] On the store's kiosk (S → ONLINE STORE), confirm **CANCELLING OFF** and **RETURNS: 5 DAYS** to start with, and that 3 days is refused.
- [ ] Turn cancelling on. Order from a PUMPE and confirm the kiosk shows the money as waiting, not in the owner's balance, and that the order's page offers **Cancel order** with the time left.
- [ ] Cancel it. Confirm the buyer has every coin back, both sides are notified, and the Delivery Terminal shows it cancelled.
- [ ] Order again and wait two in-game hours. Confirm the owner is paid then, and the order can no longer be cancelled.
- [ ] Mark it DONE, then from the order's page press **Return it** with a reason. Confirm the owner is notified and the return is at the top of the Delivery Terminal (under any open orders).
- [ ] **REFUND RETURN** and confirm the money moves from the owner to the buyer. Do another and **DECLINE** it, and confirm the buyer sees the reason.
- [ ] **CANCEL + REFUND** an open order at the Delivery Terminal and confirm the buyer is refunded.
- [ ] Pay from Revolution, cancel, and confirm the refund lands in the Revolution account.

### FoxMail

- [ ] Sign in on a fresh PUMPE and confirm **FoxMail** is on the Home Screen without visiting the App Browser.
- [ ] Claim an address; confirm the keyboard has @ and a full stop. Try to claim one somebody else has.
- [ ] As a company owner, register a domain on the **Me** tab, add a second address, and switch between them.
- [ ] Write from one PUMPE to another; confirm a notification arrives, the inbox shows it bold until read, and **Reply** fills in the address and "Re:".
- [ ] On the company's Service Kiosk, open **S → COMPANY MAIL**, read the company's mail and reply from it. Confirm the owner's personal mail is not there.
- [ ] Publish an app that calls `api.mail.send` from the company domain and confirm the mail arrives marked with the app's name; confirm it cannot send from anybody else's address.

### Tabs, home and search

- [ ] Open Foxy, Friends, Tickets, Customs, Shop, FoxMail, Revolution, BuckApp and Website Crafter; confirm each has its tabs along the bottom and that the top-left mark goes home from every tab.
- [ ] From search, open **My tickets** and **Foxy Cash** and confirm each opens on that tab or action.
- [ ] Confirm the search bar sits above the dock, the dock takes four favourites, and typing "fox" lists Foxy, Foxy Cash and FoxMail under the field before pressing anything.

### Bank Vault updates

- [ ] With a paired Bank on 11.0, publish a newer release. Confirm the Core updates itself, then within a minute or so the Vault's dashboard says it is receiving the release over the cable, restarts, and shows the new version.
- [ ] Confirm the Vault kept its own settings in config.lua, and that its data (chats, mail, orders) is all still there.
- [ ] Unpair the Vault and confirm it goes back to checking for updates on its own.

## Shop (10.2)

- [ ] On a Service Kiosk linked to a company, open **S → ONLINE STORE**. Confirm **OPEN STORE** is refused with nothing online, and again with neither home delivery nor pickup on.
- [ ] Put two products online, pick a colour and a tagline, turn home delivery on with a fee, and open. Confirm a subscription product cannot be put online.
- [ ] Install **Shop** from the App Browser on a second account's PUMPE. Confirm the store is listed in its colour, and that searching a word from its tagline finds it.
- [ ] Add two of one product and one of another, take one back out in the basket, and check out to **Where I am now** with GPS anchors up. Keep it as **Home**. Confirm the total includes the fee and the Foxy balance drops by exactly that.
- [ ] Check out again and confirm **Home** is offered as one tap.
- [ ] Try to buy from your own store with the owner's PUMPE and confirm it is refused.
- [ ] Install a **Delivery Terminal** (Easy Deployment → other roles) and link it with the owner's name and PIN. Confirm the order is on the board.
- [ ] Move the order to **Packing**, then to a stage in your own words. Keep the buyer's **Delivery** page open meanwhile and confirm it changes by itself within a few seconds, and that each step also arrives as a notification.
- [ ] Press **DONE** with a note. Confirm the buyer is notified and the order page shows the note.
- [ ] Run the same terminal on an Advanced Pocket Computer and confirm the board and the order screen fit.

### Pickup points

- [ ] Build one: a Delivery Terminal with a wireless modem for the Bank and a wired modem joined by networking cable to three chests, each with its own wired modem. One chest is reachable from the front; the other two are behind a wall.
- [ ] Press **PICKUP**, name it, set a staff PIN, choose the reachable chest as the pickup chest and **BACK** for redstone with a lamp behind the computer. Confirm the terminal switches to **COLLECT YOUR ORDER**.
- [ ] Turn pickup on for the store, and check out to the pickup point from another PUMPE. Confirm the checkout shows the six-digit code and adds no delivery fee.
- [ ] Type the code before the parcel is stocked and confirm it says the order has not arrived yet.
- [ ] Tap **STAFF**, enter the PIN, **STOCK A PARCEL**, pick the order, put the items in the pickup chest and press **STOCKED**. Confirm the pickup chest empties into a walled-off chest, and the buyer gets a notification with the code.
- [ ] Drop a block of dirt in the pickup chest, then type the code. Confirm the dirt went into a spare locker, the parcel came out into the pickup chest, and the lamp flashed.
- [ ] Type the same code again and confirm it is refused. Type five wrong codes and confirm the sixth attempt is told to wait.
- [ ] Hold **Ctrl+T** and confirm nothing happens. Hold **Ctrl+R**, then immediately hold **Ctrl+T** while it restarts, and confirm it comes back to **COLLECT YOUR ORDER**, never the shell.
- [ ] Enter five wrong staff PINs and confirm the staff door stays locked even to the right PIN, across a reboot. Then sign in as the company owner instead and set a new PIN.
- [ ] **LEAVE PICKUP MODE** and confirm Ctrl+T works normally on the board again.

### Paying from another bank

- [ ] With Revolution running, check out to a pickup point paying with **Another bank**, the Revolution Account ID and the Revolution PIN. Confirm the Revolution balance drops and the Foxy balance does not.
- [ ] Put a product costing a fraction in the basket and confirm the app says another bank pays whole amounts before asking for any PIN.
- [ ] Enter a wrong Revolution PIN and confirm nothing moves. Enter five and confirm charges on that account are locked.
- [ ] Confirm the Shop app remembered the Account ID for the next checkout, and never the PIN.

### Web pages (10.2)

- [ ] Publish a page that uses `api.data("PUT", ...)` and `api.data("LIST", ...)`, and confirm a second reader sees the first reader's record.
- [ ] Publish a page that asks `api.login{ scopes = { "balance" } }` and confirm the sheet only asks for your name, and the page never learns your balance.

## Foxy is the bank (9.4)

- [ ] Sign in on a fresh PUMPE and confirm **Foxy** installs itself and appears on the Home Screen without visiting the App Browser.
- [ ] Confirm there is no **Bank** app on the Home Screen, and that Settings has no **Account ID** entry.
- [ ] In Foxy → Bank, scroll the column and confirm the balance, your accounts, Foxy Cash, **Bet Wallet**, **Activity**, **Cash out with a code** and **Account ID + Transfer** are all reachable.
- [ ] Deposit into the Bet Wallet from Foxy, then join a CCG game and confirm the wallet funds it.
- [ ] With a tax demand open, confirm it appears at the top of the bank column and that spending is refused until it is paid.
- [ ] Transfer everything to another bank, then confirm Foxy's bank section says where the money went and still offers the Account ID.

## Paying (9.4)

- [ ] Build a cart on a Service Kiosk and confirm **Portable Mode is already on** for a kiosk that has never been configured.
- [ ] Stand in front of it and confirm the basket arrives on the PUMPE as **FOXY PAY**, and that paying it works.
- [ ] Confirm a second PUMPE standing further away cannot pay that offer.
- [ ] Confirm a kiosk sale code cannot be typed anywhere on a Foxy account — there should be no screen for it, and the Bank refuses it.
- [ ] Confirm a **withdrawal** code still works from Foxy → Bank → Cash out with a code.
- [ ] Confirm a **subscription** code still starts a subscription, and that it appears in Subs.
- [ ] On Revolution: use **Pay kiosk by code** with a Foxy kiosk's code, confirm the quote shows the merchant and fee, and that paying it credits the shop and charges the Revolution account.
- [ ] Confirm Revolution's own **Pay nearby** still works between two Revolution accounts.

## Pair Mode (9.3)

- [ ] Start a Bank Server with no wired modem and confirm it says so and offers **BANK ONLY** rather than pairing over the air.
- [ ] Attach the cable, press **CHECK AGAIN**, and confirm the other Bank Server appears as **PAIR WITH COMPUTER #n** with no code to type.
- [ ] Press it and confirm the server holding the accounts stays the **Core** and the other restarts by itself into **PUMPE BANK VAULT**.
- [ ] Pair the other way round — press the button on the empty server instead — and confirm the live ledger still ends up the Core.
- [ ] On a Bank upgraded from 9.2, confirm the activity feed reports handing each record set to the Vault, and that conversations, friends, territories, visas and tickets all still read back on a PUMPE afterwards.
- [ ] Confirm the Bank Server dashboard shows **VAULT #n LINKED OVER CABLE**.
- [ ] Pull the cable and confirm: balances, Send Money, pay codes and the bet wallet still work; Messages, Urgent Contact, Travel, tickets and app data report the Vault is not answering rather than failing oddly; and no money is lost.
- [ ] Reconnect and confirm everything resumes without a restart.
- [ ] Break the Vault deliberately (`delete /pumpe` and reinstall it), press **PAIR** on the Bank Server dashboard, and confirm a replacement pairs.
- [ ] Confirm Easy Deployment still answers from the **Core** while the Vault is down — that is what lets you rebuild the Vault at all.
- [ ] Send money inside a conversation and confirm the 10% processing fee is charged, exactly as Send Money charges it.
- [ ] Every client resolves the `PUMPE_BANK_V5` Rednet host.
- [ ] Service Kiosk uses an Advanced Computer.
- [ ] Optional customer display is an Advanced Monitor and reports as connected under **S → Rescan Display**.
- [ ] CCG uses an Advanced Computer, an Ender/wireless modem, and an Advanced Monitor; test both a 1×1 monitor at scale `0.5` and the intended larger wall.

## Easy Deployment

- [ ] On a clean pocket computer: `wget https://raw.githubusercontent.com/totallyrat/computercraftbank/main/startup.lua startup.lua`, then `startup`. Confirm the first screen is the big PUMPE installer and nothing else.
- [ ] Tap **INSTALL PUMPE**. Confirm it downloads, restarts, and opens **the PUMPE** — not a Bank. `ls /pumpe` shows `pumpe.lua`, `installer.lua`, `config.lua` and `lib/`, and no `bank_server.lua`.
- [ ] On another clean computer press the down arrow and type `shop`, a letter at a time. Confirm the results change with every key and the Service Kiosk comes first. Install it, and confirm it restarts as a Service Kiosk.
- [ ] Start typing on the first screen without pressing the arrow: the search opens with that letter in it.
- [ ] Search `casino`, `web`, `gps`, `vault` and `pickup`: CCG Bet Console, Internet Server, GPS Anchor, Bank Vault, Delivery Terminal.
- [ ] Open a result and press **< BACK**: the search still holds what was typed. Up from the first result goes back to the PUMPE.
- [ ] Search `bank`, open **Bank Server**, install: it asks for the code. A wrong code installs nothing; `4040` installs a Bank that reaches its dashboard.
- [ ] Open `/pumpe/installer.lua` on a PUMPE: the first screen says **OPEN PUMPE** and **REINSTALL**. Reinstall and confirm the phone keeps its settings and data.
- [ ] Open `/pumpe/config.lua` on any device but the Bank: `government_key` is `CLIENT-NO-GOVERNMENT-ACCESS`.
- [ ] Put your own program in `/startup.lua`, run `/installer.lua` from the root, install something: your `/startup.lua` is kept and the program starts straight away.
- [ ] With HTTP switched off in the server config, Easy Deployment says so and installs nothing.

## Automatic Internet Updates

- [ ] Enable ComputerCraft HTTP and allow the chosen HTTPS release domain.
- [ ] Set `update_manifest_url` in the Bank Server's local `config.lua`.
- [ ] Host the manifest and all listed files together with their relative paths intact.
- [ ] Start on an older version, publish a higher version, and confirm the dashboard changes from **CHECKING INTERNET** to **DOWNLOADING** and **RESTARTING**.
- [ ] Confirm the Bank Server database and custom government key survive the update.
- [ ] Corrupt one hosted file and confirm its checksum fails without replacing the installed release.
- [ ] On a nearly full Bank, publish a new release and confirm the dashboard reclaims `/updates`, logs how much it freed, and completes the update.
- [ ] Fill the Bank so no release can fit and confirm the dashboard reads **NEEDS n KiB FREE** rather than **DOWNLOAD FAILED**, and that account data is untouched.
- [ ] Replace one shared library on the Bank with an older copy, restart it, and confirm Easy Deployment repairs the whole runtime rather than only `bank_server.lua`, and that `config.lua` reports the new version only once every file verified.
- [ ] Put a newer `pumpe.lua` beside an older `lib/ui.lua` on a PUMPE and confirm it still starts, with Urgent Contact ringing from the Home Screen.
- [ ] Publish a new release, let the Bank take it, then install a role from it and confirm the client receives that release's program rather than a cached older one.
- [ ] Replace a client's program with an older release's copy and confirm it repairs itself on the next check instead of running mismatched.
- [ ] Clear `/updates` by hand, restart the Bank, and confirm it still starts and repairs the depot online instead of stopping at the Easy Deployment repair screen.
- [ ] Remove one manifest file and confirm the whole release is rejected.
- [ ] Start an older client and confirm it updates from the Bank Server and reboots before opening its role.
- [ ] Leave an older client dashboard open, publish a newer release, and confirm its live check installs and reboots without manual input.
- [ ] With the Bank on the current version, leave a client dashboard open and confirm it does not repeatedly launch Easy Deployment; only a cheap version probe should run.
- [ ] Confirm `release_manifest.json` lists `border_controller.lua` and `ccg.lua` under `extra_files`, never under `files`.
- [ ] Update a Bank from a release that predates `extra_files`, then confirm it reports **VERIFYING DEPOT**, refreshes `/updates/ccg.lua` and `/updates/border_controller.lua`, and writes `/updates/.depot`.
- [ ] Delete `/updates/.depot` and corrupt one depot program; confirm the next check repairs it from the manifest and stamps the depot again.
- [ ] Publish a release whose `startup.lua` carries an older `INSTALLER_VERSION` and confirm Easy Deployment refuses it instead of rebooting in a loop.
- [ ] With HTTP enabled, publish a new release and confirm a PUMPE, kiosk and CCG console each install it **directly from the manifest**, without the Bank's rednet depot being used. Before 8.0 every client silently fell back to the depot.
- [ ] Take a Bank that reached 7.1 by self-updating, open the Admin Terminal, and confirm `Government1234` is accepted. Confirm a key deliberately set in `config.lua` is still honoured.
- [ ] Leave an unassigned Easy Deployment file on a clean computer, publish a newer release, restart it, and confirm the installer updates itself before showing the role list.
- [ ] Confirm a Bank update reboots directly back into the Bank without displaying Easy Deployment or depending on an active deployment server.

## Core banking

- [ ] Create two accounts and confirm each starts with the configured balance.
- [ ] Restart the Bank Server and confirm both accounts still exist.
- [ ] Send `$100` and confirm the review shows `$100` received, `$10` fee, and `$110` paid.
- [ ] Confirm the sender history records the transfer and processing fee separately while the recipient receives exactly `$100`.
- [ ] Send up to a total of `$2,000` in one in-game day, then confirm one additional cent is rejected by the Bank Server.
- [ ] Advance to the next in-game day and confirm the Send Money limit resets.
- [ ] Try a wrong PIN and an insufficient balance.
- [ ] Open Sign In and Set Up New Account PIN pads on a Pocket Computer and confirm both touch and physical digit entry work without an error.

## PUMPE phone experience

- [ ] On a fresh PUMPE, confirm start-up spells **PUMPE** one letter at a time, blinks three times, then holds **Small yet Mighty**.
- [ ] Confirm onboarding asks new-or-existing first, then username, then PIN twice, and that mismatched PINs are refused.
- [ ] Complete the six-step guide, then re-open it from Settings under **How PUMPE Works** and confirm **Done** returns to Settings.
- [ ] Confirm **Skip** on the guide during sign-up still leaves the account signed in.
- [ ] Confirm **Setting up your Foxy Account** and **Preparing your PUMPE** animate without forcing an unnecessary reboot.
- [ ] On an Advanced Pocket Computer at its native 26×20 size, confirm every onboarding line, header, button label, and footer is fully visible.
- [ ] Confirm every app icon fits on one Home Screen page, that each name under an icon is readable, and that tapping either the icon or its name opens the right app.
- [ ] Confirm PUMPE Pay contains only Code Pay and Send Money.
- [ ] Confirm both cards are fully readable and Send Money shows the 10% processing fee and `$2,000` daily limit.
- [ ] Open Wallet, Activity, Events, Tickets, Notifications, and Subscriptions with long sample names and confirm content wraps without overlapping controls or the footer.
- [ ] Trigger a long payment confirmation and error message and confirm every line remains readable until the user responds or the message completes.
- [ ] Leave the PUMPE untouched for 60 seconds and confirm the Lock Screen appears with the correct in-game time and day.
- [ ] Open it before 120 seconds and confirm no PIN is required.
- [ ] Lock it again, wait beyond 120 seconds, and confirm a wrong PIN stays locked while the correct PIN opens PUMPE.
- [ ] Confirm touch, keyboard, PIN-pad, and text-entry activity each reset the inactivity timer.

## ComputerCraftGaming

- [ ] Open **Bet** and confirm it asks for the Foxy Account PIN before showing the lobby-code screen; a wrong PIN must not open the app.
- [ ] Enter a lobby code longer than 24 characters with mixed letters and numbers. Confirm the field scrolls as you type and the PUMPE joins with the complete code.
- [ ] Open **Bet Wallet**, transfer money in with the PIN, and confirm the normal Foxy Account and Bet Wallet balances change by exactly the same amount in opposite directions.
- [ ] Transfer a partial Bet Wallet balance back to the Foxy Account with the PIN and confirm held winnings cannot be withdrawn early.
- [ ] Create a Heads or Tails lobby, join from two PUMPEs with different display names/picks, place wagers, and confirm the screen lists both as **READY**.
- [ ] Start Heads or Tails and confirm the big-screen flip, PUMPE waiting animation, server-selected result, exactly `2×` winning payout, and losing wager settlement.
- [ ] Create a Race lobby, place wagers across all six colors, and confirm all six animated lanes remain visible on a 1×1 monitor and the winning color receives exactly `3×`.
- [ ] Create a Survivor lobby and confirm **Start** stays disabled with fewer than two ready players.
- [ ] In Survivor, use each joystick direction and **PUSH** from multiple PUMPEs. Confirm the screen tracks movement, rapid Push taps respect cooldown, the ring shrinks, eliminated players switch to spectating, and the last player receives exactly `3×`.
- [ ] Win a round near the end of an in-game day. Confirm the payout remains in **Holding** through the day rollover and releases only after a complete 24 in-game hours at the shown day/time.
- [ ] Leave a waiting lobby and let another waiting lobby expire. Confirm each reserved wager is refunded exactly once.
- [ ] Restart the CCG computer during a lobby and confirm it resumes that lobby. Restart the Bank during Survivor and confirm every wager is refunded instead of selecting an arbitrary winner.
- [ ] Attempt to alter the CCG/PUMPE payload with a preferred outcome, payout, or winner and confirm the Bank ignores it and settles only its own result.
- [ ] Confirm Home Play is not shown in this release; only Bet Play is installed.

### Auto Mode

- [ ] Start Auto Mode on one game, confirm it asks for the stop code twice, and refuse a mismatch.
- [ ] Join with one PUMPE, mark ready, and confirm the console counts down and starts the round with no operator input.
- [ ] Confirm the result screen counts down and the next lobby opens with a new join code.
- [ ] Let a lobby expire with nobody joined and confirm a fresh lobby opens instead of returning to the game menu.
- [ ] Tap **STOP AUTO**, enter a wrong code, and confirm Auto Mode keeps running.
- [ ] Enter the correct code and confirm the console returns to the game picker and cancels the open lobby with refunds.
- [ ] Start Auto Mode with **Rotate All Games**, reboot the console, and confirm it resumes Auto Mode on the next game instead of showing the menu.
- [ ] Confirm Survivor rounds in Auto Mode wait for at least two ready players.

## PUMPE home screen

- [ ] Confirm the dock starts empty with four **+** slots, and that tapping one opens the picker.
- [ ] Pick four apps, confirm they appear in the dock on every page, and confirm they survive a restart.
- [ ] Try to pick a fifth and confirm it is refused until one is removed.
- [ ] Confirm **Edit Your Dock** in Settings opens the same picker.
- [ ] With unread messages waiting, confirm the count appears as a badge in the Friends icon's corner, both in the grid and in the dock.
- [ ] Confirm BuckApp opens on the balance and reaches payments, the Bet Wallet and Activity.
- [ ] Confirm Friends reaches Messages, Friends and Urgent Contact, and badges what is waiting.
- [ ] Confirm Tickets reaches both events and your tickets, and Customs reaches both visas and territories.
- [ ] Page to the notification centre and confirm unread alerts are bright with a coloured bar, read ones are faded, and each shows its arrival time.
- [ ] Tap an alert and confirm the whole message opens on its own screen with **< Alerts** to return.
- [ ] With more alerts than fit, confirm **v** and **^** scroll the list and are greyed out at each end.
- [ ] Confirm **Mark all read** fades every row and clears the `!` in the page dots.
- [ ] Have someone send you money while a different app is open and confirm a banner drops across the top, then the screen repaints.
- [ ] Sign in with unread alerts already waiting and confirm no banner storm.

## Friends, Messages, and Urgent Contact

### Friends

- [ ] Search a partial name and confirm the match appears and your own account never does.
- [ ] Send a request, confirm the other PUMPE shows a Friends badge and an alert, and accept it.
- [ ] Send the same request twice and confirm only one alert arrives.
- [ ] Have both people request each other and confirm they become friends immediately.
- [ ] Decline a request and confirm neither side gains a friend.
- [ ] Remove a friend and confirm they disappear from both lists.

### Messages

- [ ] Start a chat from Friends and from Messages and confirm both open the same conversation.
- [ ] Send a message and confirm the other PUMPE badges Messages and raises one alert.
- [ ] Send several more without opening the chat and confirm no further alerts arrive.
- [ ] Open the chat and confirm the badge clears.
- [ ] Ask for money, confirm the request appears for the other person, pay it with the PIN, and check both balances moved by the amount plus the 10% fee.
- [ ] Decline a money request and confirm no money moves.
- [ ] Create a group of three, send a message, and confirm both other PUMPEs are notified.
- [ ] In a group, confirm Send money asks who to pay.

### Urgent Contact

- [ ] Reach a friend while their PUMPE sits on a different app, and confirm the full-screen ring takes over.
- [ ] Decline and confirm the caller is told.
- [ ] Accept, type from both sides, and confirm each line appears on the other screen within about a second.
- [ ] Send money and pay a request inside the call and confirm the PIN is required.
- [ ] Press Save on one PUMPE only, hang up, and confirm nothing was written to Messages.
- [ ] Press Save on both, hang up, and confirm the transcript appears in the direct chat.
- [ ] Hang up from each side in turn and confirm the other side is told.
- [ ] Leave a call unanswered for 30 seconds and confirm both sides get a missed-call alert.
- [ ] Start a call, restart the Bank Server, and confirm the call ends rather than hanging.
- [ ] Confirm a second call is refused while one is already open.

## Foxy

- [ ] Install the **App Server** role, confirm it starts and reports Foxy already in its catalogue.
- [ ] On a PUMPE open **Apps**, confirm Foxy is listed, install it, and confirm the bar fills and the tick draws before it lands on the Home Screen.
- [ ] Open Foxy and confirm the wordmark sweeps in, then the home page offers **Bank** and **Account**.
- [ ] In Bank, confirm the card shows your name and a grouped card number, that the light band sweeps across it once, and that your balance is underneath.
- [ ] Tap `+ New account`, name it, and confirm it appears under the balance with a zero balance.
- [ ] Move money from Main into it and confirm both balances change by the same amount and the total is unchanged.
- [ ] Move it back, then close the account, and confirm the money returns to Main.
- [ ] Scroll to **Foxy Cash**. With no friends, confirm it says so rather than offering a broken send.
- [ ] Add a friend, send them money, and confirm the fee is 2%, that they receive the whole amount, and that the sender pays amount + fee.
- [ ] Confirm Foxy Cash refuses somebody who is not a friend.
- [ ] Send more than the old `send_money_daily_limit` in one go and confirm Foxy Cash has no ceiling.
- [ ] Change your name in **Account**, confirm the old name frees up and the new one can be paid.
- [ ] Change your PIN and confirm the old one stops working everywhere.
- [ ] Issue a tax demand and confirm Foxy Cash and moving money out of Main are both refused, while moving savings back into Main still works.

## The App Browser and Dev Mode

- [ ] With the App Server stopped, open **Apps** and confirm it says the server is offline rather than hanging.
- [ ] Watch the Bank's dashboard while a PUMPE downloads an app and confirm the Bank is not involved.
- [ ] In POS Settings tap **ENTER DEV MODE**, enter the company owner's PIN, and confirm `/apps/` is created.
- [ ] Confirm a kiosk with no company linked is told to link one first.
- [ ] Put a `.lua` file in `/apps/`, publish it with a name and description, and confirm it appears in every PUMPE's App Browser.
- [ ] Install it on a PUMPE, open it from the Home Screen, and confirm it runs.
- [ ] Edit the file, publish again, and confirm the App Browser offers **Update** and the version number rises rather than a second copy appearing.
- [ ] Publish something that is not valid Lua and confirm the App Server refuses it before any PUMPE sees it.
- [ ] Publish an app that errors on purpose and confirm the PUMPE reports it and returns to the Home Screen instead of crashing.
- [ ] Delete your own app from the App Browser and confirm it leaves the catalogue; confirm somebody else's cannot be deleted.
- [ ] **Remove from PUMPE** an installed app and confirm it leaves the Home Screen but stays in the store.
- [ ] Open **BuckApp** and confirm the closing-down banner and that **Move to Foxy** opens the App Browser.

## FoxyLogin and Yap

- [ ] Publish `apps/yap.lua` from Dev Mode and install it on a PUMPE.
- [ ] Open it and confirm the Foxy sheet slides up, names Yap, and lists your account name and who your friends are — and nothing else.
- [ ] Tap **Not now** and confirm the app closes without signing in.
- [ ] Open it again, approve, and confirm it goes straight in the next time with no second question.
- [ ] Confirm **Settings → Connected Apps** lists Yap, and that signing out of it there makes the app ask again.
- [ ] Post something and confirm it appears at the top of your own feed.
- [ ] From a friend's PUMPE, confirm your post is marked with `*` and sits above every stranger's, even one posted more recently.
- [ ] Like a post from another PUMPE and confirm the count rises on both; unlike it and confirm it falls.
- [ ] Like the same post twice and confirm it stays at one.
- [ ] Reply to a post and confirm the reply shows under it for everybody.
- [ ] Confirm you can delete your own post and cannot delete somebody else's.
- [ ] Scroll with the two buttons on the right edge and confirm the posts never draw underneath them.
- [ ] Post the longest text the composer allows and confirm the feed truncates it with `..` rather than overflowing.

## In-app purchases

- [ ] Publish an app from a Dev Mode kiosk linked to a company, and confirm the Bank records who owns it (a second publish re-tries if the Bank was offline).
- [ ] Buy something in an app and confirm the sheet names the app, the price, the tax and who is being paid **before** asking for the PIN.
- [ ] Enter the wrong PIN and confirm nobody is charged.
- [ ] Confirm the buyer is down the full price, the publisher is up 70%, and government revenue is up 30%.
- [ ] Buy while a tax demand is outstanding and confirm it is refused like any other payment.
- [ ] Start a subscription, wait an in-game day, and confirm it is charged again and split the same way.
- [ ] Cancel it under **Settings → App Settings** and confirm it stops.
- [ ] Let a subscription come due with too little money and confirm it stops rather than overdrawing.
- [ ] Confirm one app cannot see another app's purchases.

## Yap Boost

- [ ] Open one of your own yaps and confirm **Boost this yap** is offered; open somebody else's and confirm it is not.
- [ ] Buy the $10 boost and confirm that yap rises above your friends' in the feed, marked with `^`.
- [ ] Confirm your **other** yaps did not rise — a one-off covers one yap.
- [ ] Buy the $20 a day boost and confirm every yap you post rises.
- [ ] Cancel it and confirm your yaps drop back.

## Revolution

- [ ] Install **Revolution** from the App Browser and host it on a 3rd Party Bank Server.
- [ ] Confirm the server reports one hour of clearing and no fee.
- [ ] Move money in from Foxy with your Account ID, and confirm it shows as **clearing** rather than available.
- [ ] Confirm it cannot be spent or moved on until it clears.
- [ ] Wait one in-game hour and confirm it becomes available.
- [ ] Send money to another Revolution account and confirm **no fee** is taken, unlike Foxy's ten per cent.
- [ ] Open a charge with **Take a payment**, stand next to another Revolution user, and confirm their **Pay** screen finds it.
- [ ] Walk far away and confirm the charge is no longer found.
- [ ] Pay it and confirm the payer is down exactly the price, and the taker sees it clearing.
- [ ] Try to pay the same charge twice and confirm it is gone.
- [ ] Try to pay your own charge and confirm it is refused.
- [ ] With no GPS anchors on the network, confirm both screens say so rather than failing oddly.

## CCG Server

- [ ] Install **CCG SERVER** from Easy Deployment and confirm it asks for the operator code once, then comes up without asking again.
- [ ] Enter the wrong code and confirm it refuses.
- [ ] With no CCG Server running, open Bet on a PUMPE and confirm it says no CCG Server is running rather than hanging.
- [ ] Start the CCG Server, register a console, and run a full Heads or Tails round: join, wager, start, settle. Confirm the winner's payout is exactly the wager times two.
- [ ] Run a Race round and confirm the payout is the wager times three.
- [ ] Run a Survivor round with two players and confirm it settles on a winner.
- [ ] Confirm the Bet Wallet still deposits and withdraws from the **Bank**, with the CCG Server switched off.
- [ ] Leave a lobby after wagering and confirm the stake returns to the Bet Wallet.
- [ ] Cancel a lobby from the console and confirm every wager returns.
- [ ] **Switch the CCG Server off with wagers in an open lobby.** Confirm the money is not in the wallet yet, wait two in-game hours, and confirm the Bank gives it back on its own.
- [ ] Restart the CCG Server during a Survivor round and confirm everyone is refunded rather than a winner being guessed.
- [ ] Update a Bank that had a lobby open at 9.0 and confirm the wagers are returned once, with a line in the activity feed.

## Pair Mode

- [ ] On a fresh Bank Server confirm it asks **SOLO** or **PAIR** before it starts, and that choosing SOLO behaves exactly like every Bank before 9.0.
- [ ] Choose PAIR on a Bank that already has accounts, open a second Bank Server, choose PAIR there, and type the first one's code into it. Confirm they pair.
- [ ] Confirm the server holding the accounts became the **Core** and the new one the **Vault**.
- [ ] Repeat the other way round — type the *empty* server's code into the *live* one — and confirm the live one is still the Core. A fresh computer must never demote a live ledger.
- [ ] With the pair up, install a role from Easy Deployment and confirm the download is served by the Vault, not the Core.
- [ ] Open an app that keeps records (Yap) and confirm posting works, then confirm the Core's `/pumpe` holds no app data.
- [ ] Stop the Vault and confirm app records report the Vault is offline rather than appearing empty.
- [ ] Restart both and confirm they come back paired without asking again.
- [ ] Confirm **both** halves actually start. 9.0.0 killed whichever started second with "Hostname in use" because both claimed the ledger name.
- [ ] Confirm a Bank Transfer *into* this bank still works with the pair up, which is what proves the ledger name is held by the Core rather than by nobody.
- [ ] Confirm banking (balance, Send Money, Pay) is unaffected by stopping the Vault.

## Third-party banks

- [ ] Press **BANK SERVER** in Easy Deployment and confirm it asks which kind before anything else.
- [ ] Confirm **FOXY BANK SERVER** still asks for `4040` and **3RD PARTY BANK SERVER** asks for nothing.
- [ ] With no Bank Apps published, confirm the 3rd Party server explains what a Bank App is instead of showing an empty list.
- [ ] Install **BuckApp** from the App Browser on a PUMPE, open it with no BuckApp server running, and confirm it says so rather than hanging.
- [ ] Start a 3rd Party Bank Server, choose BuckApp, and confirm the PUMPE app finds it.
- [ ] **Reboot that computer** and confirm it comes straight back up rather than reporting UNKNOWN ROLE. That was broken from 9.0 to 9.2.0.
- [ ] Write a boot marker naming a role that does not exist, reboot, and confirm the computer checks for an update and then opens the role picker rather than stopping dead.
- [ ] Publish a newer release and confirm the 3rd Party Bank Server auto-updates like every other role. It never did before 9.2.3.
- [ ] Confirm its dashboard shows the version it is running, and that the version matches the rest of the network.
- [ ] Do the same for the CCG Server.
- [ ] Open a BuckApp account and confirm it opens **empty** — a third-party bank mints no money.
- [ ] Confirm your Foxy name and PIN do **not** sign you in to BuckApp.
- [ ] Confirm BuckApp is no longer on the home screen of a fresh PUMPE, and that the built-in **Bank** tab still has Continue, Bet Wallet and Activity.

## Bank Transfer

- [ ] Confirm your Account ID is sixteen digits and is shown in Foxy → Bank → Account ID + Transfer.
- [ ] Transfer everything from Foxy to your BuckApp Account ID. Confirm the amount arrives, and that the total money across both banks is unchanged.
- [ ] Confirm **Foxy's bank section no longer opens** and says where the money went.
- [ ] Confirm Send Money, Pay and every other spending feature refuse while the money is elsewhere.
- [ ] Confirm somebody sending you money is told your account has moved rather than the money vanishing into it.
- [ ] Transfer back from BuckApp to your Foxy Account ID and confirm Foxy's bank section reopens with the money in it.
- [ ] Type an Account ID at a bank that is not running and confirm it says so and takes nothing.
- [ ] Enter the wrong PIN and confirm nothing leaves the account.
- [ ] Stop the receiving Bank Server *mid-transfer* and confirm the money is reported as held rather than lost, and that it settles or returns on its own within a minute.

## Settings

- [ ] Confirm Settings lists Network, Storage, Updates, App Settings, Connected Apps, How PUMPE Works, Edit Your Dock, Sign Out and Close PUMPE, paging if the screen is short.
- [ ] Open **Storage** and confirm it reports free space and lists each installed app with its size.

## The modem switch (9.5)

- [ ] Turn the **modem off** and confirm you are **still signed in**: the Home Screen still opens, the header reads **Offline** where the balance was, and you are not sent back to the welcome screen.
- [ ] Confirm Settings still opens and still reaches **Network**, so the radio can be turned back on.
- [ ] Open an app you downloaded and confirm it still opens.
- [ ] Open something that needs a server — Foxy's bank, the App Browser, Tax — and confirm it says the modem is off immediately rather than pausing.
- [ ] With the modem off, confirm the Lock Screen opens on a tap instead of asking for a PIN it cannot check.
- [ ] Turn the modem back on and confirm banking works again **without signing in again**.
- [ ] Restart a PUMPE with the modem off. Confirm it opens on the Home Screen under your name rather than the welcome screen, and that Settings → Network still turns the radio back on.
- [ ] After that restart, confirm opening the App Browser or a bank app does **not** quietly put the radio back on: turn it on deliberately, and only then should anything reach the network.

## Updates (9.5)

- [ ] Publish a newer release and confirm the PUMPE shows a **fullscreen alert** listing what changed, with **Update now** and **Later**.
- [ ] Confirm the list matches the new release's changelog headlines, and the alert names the release (for example `10.0 Pre`).
- [ ] Tap **Later** and confirm nothing installs and the alert does not come back on its own.
- [ ] Open **Settings → Updates**, tap **Check now**, and confirm the same alert comes back.
- [ ] Tap **Update now** and confirm the phone downloads, restarts and comes back on the new version.
- [ ] Switch Updates to **Install automatically**, publish another release, and confirm it installs without asking.
- [ ] Confirm a Bank Server, App Server and kiosk all update themselves silently — none of them should be waiting for a tap.
- [ ] With the modem off, confirm the PUMPE does not check for releases at all and Settings → Updates says so.

## The web as code (10.1)

- [ ] In Website Crafter, make a website and pick the **Foxy** template. Confirm the editor shows it a line at a time.
- [ ] Tap **Check** and confirm it says the program parses. Break a line on purpose, check again, and confirm it names what is wrong.
- [ ] Confirm publishing broken code is refused by the Internet Server rather than accepted.
- [ ] Publish the Foxy page, wait for it to open, and visit it from **another** PUMPE. Confirm it draws, and that **Sign in with Foxy** raises the consent sheet and then shows your name.
- [ ] Confirm the Internet app opens on an address bar and a short history, with **no list of every site**.
- [ ] While a page is open, confirm `/pumpe/web/` on that computer holds the file; leave the page and confirm it is gone.
- [ ] Restart a PUMPE and confirm `/pumpe/web/` is empty.
- [ ] Publish a website that tries `fs.delete("/")` and confirm it stops with an error rather than doing anything.
- [ ] Open a site that was published before 10.1 and confirm it says its owner has to publish it again.

## Search and App Actions (10.0 Simple)

- [ ] Confirm the dock shows **search** first and three favourites after it, on every Home Screen page.
- [ ] Search for `cash` and confirm **Foxy Cash** is offered. Tap it and confirm Foxy opens **at Foxy Cash**, not at its front door, and closes when you leave it.
- [ ] Search for `modem` and confirm **Network** is offered under Settings; tap it and confirm you land on the modem switch.
- [ ] Search for something that is not installed and confirm **Look in the App Browser** carries the words over.
- [ ] In Settings, search `up` and confirm only Updates is left. Clear it and confirm the full list returns.
- [ ] In the App Browser, search for part of an app's name and confirm the list narrows.
- [ ] Confirm the Home Screen holds twelve apps per page rather than nine.

## Reminders and QuickActions (10.0 Simple)

- [ ] Set a reminder for one in-game hour from now as a **banner**. Wait it out on the Home Screen and confirm it drops in and goes.
- [ ] Set another as a **full screen alert** and confirm it waits for Got it.
- [ ] Confirm a reminder that has fired is marked Done and does not come back.
- [ ] Build a QuickAction with a **Tell me** step and a **Repeat x3**, run it on demand, and confirm the banner appears three times.
- [ ] Add an **Open** step pointing at an app action and confirm running the QuickAction opens that app there.
- [ ] Set a QuickAction to run every day at the current hour, leave the Home Screen open, and confirm it runs once and not again until the next in-game day.
- [ ] Put a QuickAction on the Home Screen and confirm its icon runs it rather than opening anything.
- [ ] Delete a QuickAction that was on the Home Screen and confirm the icon goes with it.

## The web (10.0)

- [ ] From Easy Deployment, open **SERVERS** and confirm it lists Bank Server, Bank Vault, App Server, Internet Server and CCG Server.
- [ ] Install **INTERNET SERVER** on a fresh computer and confirm its terminal comes up saying nothing is published yet.
- [ ] Install **BANK VAULT** on a fresh computer straight from that tab. Confirm it starts, says it is not paired, and that pairing from the Bank Server over the cable then works -- with nothing downloaded from the Bank.
- [ ] Install **Website Crafter** and the **Internet** app from the App Browser.
- [ ] In Website Crafter, reserve a domain. Confirm the letters land one at a time, that it says **You're in, [your name]**, and that the domain appears on a card.
- [ ] Confirm a name somebody else already has is refused, and so are `ab`, `two words`, `a.name` and `-dash`.
- [ ] Reserve a second domain, then confirm a third is refused: two per account.
- [ ] Start from a template, change a line, and publish.
- [ ] In the Internet app on **another** PUMPE, go to the domain and confirm it says **We're still preparing. Come back soon.**
- [ ] Wait two in-game hours and confirm the site opens and runs.
- [ ] Edit the site and publish again. Confirm it goes down for half an in-game hour and comes back with the change.
- [ ] Rename the domain. Confirm the website follows the new name, and that reserving the old name on another account gives an empty site rather than the first owner's pages.
- [ ] Delete a website and confirm the name is free for somebody else.
- [ ] Turn the Internet Server off. Confirm Website Crafter still opens, still edits and still saves, and that the Internet app says no Internet Server is running.

## Start-up and updating (10.0)

- [ ] Start a PUMPE and confirm the letters land, the tagline holds about two seconds, and the Home Screen follows -- no blinking wordmark.
- [ ] Publish a release, accept the update, and confirm the wordmark sits over a filling bar for about twenty seconds before the phone restarts.
- [ ] Confirm a Bank Server, App Server and Internet Server all update without any twenty second screen: those are unattended machines.

## Fast Bank Transfer (9.5)

- [ ] With money in Foxy, install **Revolution** and open an account. Confirm it offers to bring your money over and lists **Foxy** with the right balance.
- [ ] Pick Foxy and confirm the **PUMPE's own** sheet appears, asks for your PIN, and that Revolution never asks for it.
- [ ] Confirm the whole balance arrives at Revolution, that the total money across both banks is unchanged, and that Foxy's bank section says where the money went.
- [ ] In Foxy, tap **Bring it back here** and confirm the phone opens Revolution, which asks for its **own** PIN and pushes the money home.
- [ ] Confirm the money is back in Foxy and the account is open again.
- [ ] Confirm a bank app is never offered a transfer to itself, and that **Foxy** appears once in the list rather than twice.
- [ ] Cancel the PUMPE's sheet, or type the wrong PIN, and confirm nothing moves.

## App permissions and App Settings

- [ ] Publish `apps/yapchat.lua` from Dev Mode and install it on two PUMPEs whose owners are Foxy friends.
- [ ] Open it and confirm the notifications question comes up **before** the Foxy sign-in sheet.
- [ ] Tap **Not now**, then reopen the app, and confirm it does not ask again.
- [ ] Confirm **Settings → App Settings** lists Yap Chat as blocked, and that allowing it there makes notifications work without the app asking again.
- [ ] With notifications blocked, send a message from the other PUMPE and confirm nothing arrives and the sender is told why.
- [ ] Turn **Fullscreen: on** in App Settings, send a message, and confirm the recipient gets the fullscreen alert with Yap Chat's name on it.
- [ ] Block notifications again and confirm **Fullscreen** goes off with them, and that re-allowing notifications leaves fullscreen off.
- [ ] Confirm an app banner shows the app's name beside the title, so it is not mistaken for the Bank's own.
- [ ] Tap **Forget this app** and confirm it disappears from App Settings and asks from scratch next time.

## Yap Chat

- [ ] Open the app and confirm it asks for your PIN before showing any message.
- [ ] Enter the wrong PIN and confirm it refuses and closes rather than opening the inbox.
- [ ] Enter the wrong PIN five times and confirm the app is locked out for a couple of minutes, then works again.
- [ ] Send a message and confirm it arrives on the friend's PUMPE and nowhere else — check a third PUMPE cannot see it.
- [ ] Confirm the conversation opens at the newest message rather than the oldest.
- [ ] Read a message, wait one in-game day, reopen the conversation on **both** PUMPEs, and confirm it is gone from each.
- [ ] Leave a message unread, wait three in-game days, and confirm it is still there.
- [ ] Tap **Call** in a conversation and confirm the other PUMPE rings fullscreen, saying **YAP CHAT CALL** and who is calling.
- [ ] Accept the call and confirm it behaves exactly like an Urgent Contact.
- [ ] Confirm the chat list shows an unread count for a friend who has messaged you.
- [ ] Send the longest message the composer allows and confirm the conversation truncates rather than overflowing.

## Regression: an app can write at all

- [ ] In Yap, post something, like a post and reply to one, and confirm none of them reports **That app has no id** — that was the 8.4.0 bug.

## Proximity Ticket Scanning

- [ ] With four GPS anchors up, open a ticket on a PUMPE, turn on **PROXIMITY SCAN** at the Event Kiosk, and confirm the holder is asked and not somebody standing closer without a ticket.
- [ ] Accept on the PUMPE and confirm the name and ticket type land on the organiser's screen and the ticket reads USED.
- [ ] Scan again with the same ticket open and confirm it reports nobody nearby rather than admitting twice.
- [ ] Close the ticket, wait past `present_max_age_ms`, and confirm scanning no longer finds that PUMPE.
- [ ] Decline on the PUMPE and confirm the ask moves to the next person with a ticket up.

## Proximity Visa

- [ ] Turn on **PROXIMITY VISA**, open a travel document on a PUMPE, and confirm the traveller is asked.
- [ ] Confirm the popup warns that the gate opens for two seconds and to stand close.
- [ ] Accept and confirm the gate pulses redstone for two seconds, then closes.
- [ ] Confirm the first crossing records an entry and the next one records an exit, with no Enter/Exit buttons pressed.
- [ ] Try it with a document for another territory and confirm it is refused with a reason, and the gate stays shut.
- [ ] Leave it running with nobody nearby and confirm it keeps searching rather than stopping.

## Portable Mode

- [ ] Turn **PORTABLE MODE** on in POS Settings and confirm the receipt's NEARBY button becomes FIND.
- [ ] Tap **FIND**, accept on the nearest PUMPE, and confirm their name appears at the top of the receipt before any product is added.
- [ ] Ring up items, press PAY, and confirm the PUMPE shows each line and the total, then asks for the PIN.
- [ ] Confirm the money moves only after that second confirmation.
- [ ] Back out on the PUMPE after the basket arrives and confirm the sale ends rather than being offered to someone else, and that its payment code stops working.
- [ ] Turn Portable Mode off and confirm NEARBY and payment codes behave as before.

## Government messages

- [ ] From an account in the Admin Terminal, send **ANNOUNCE TO THEM** as a banner and confirm only that account sees it.
- [ ] Send one as full screen and confirm it stays until Continue, and that nobody else gets it.
- [ ] Send a **TEXT MESSAGE** and confirm a Government thread appears in that PUMPE's Messages.
- [ ] Reply from the PUMPE and confirm it reaches the terminal, and that **MESSAGES** on the dashboard highlights the thread as waiting.
- [ ] Confirm the PUMPE cannot ask the Government for money or send it money in that thread.
- [ ] Ask for money from the terminal, pay it from the PUMPE, and confirm the balance drops and tax revenue rises.
- [ ] Send money from the terminal and confirm the balance rises.
- [ ] Confirm every government message lands in the one thread rather than making a new chat each time.

## Payment lockout under a tax demand

- [ ] Issue a tax demand and confirm code payments, sending money, buying a ticket, a visa fee, and the Bet Wallet all refuse with a message naming the demand.
- [ ] Confirm the account can still *receive* money.
- [ ] Pay the demand and confirm every payment feature works again immediately.
- [ ] Issue a government money request as well as a demand and confirm the request can still be paid.

## Proximity Pay

- [ ] Install four GPS Anchors with wireless modems, spread out and not all at one height, and confirm each reports the coordinates you typed.
- [ ] Run `gps locate` on an ordinary computer in range and confirm it resolves.
- [ ] Confirm a kiosk with no fix refuses **NEARBY** and says to add anchors.
- [ ] Stand two PUMPEs at different distances, tap **NEARBY**, and confirm the closer one gets the full-screen offer.
- [ ] Tap **Not mine** and confirm the offer moves to the second PUMPE and disappears from the first.
- [ ] Decline on both and confirm the kiosk reports nobody nearby rather than charging anyone.
- [ ] Accept an offer and confirm the PIN rules and daily limits match a normal code payment, and the transaction log matches.
- [ ] Walk far away, wait for the position to go stale, and confirm you stop being offered payments.

## Service Kiosk and monitor

- [ ] Register and link a company.
- [ ] Add at least three one-time products and one subscription product.
- [ ] Confirm the top tabs are **Favorited**, **All Products**, and **Subscriptions**.
- [ ] Toggle `F` beside products and confirm the Favorited tab updates.
- [ ] Add enough products to require the right-side page buttons and confirm every product remains reachable.
- [ ] Confirm the receipt stays on the left and **PAY** stays at its bottom.
- [ ] On a 1×1 Advanced Monitor at text scale `0.5`, confirm names, quantities, prices, and the total fit without overlap.
- [ ] Tap the same item twice and confirm the monitor shows `2x`.
- [ ] Clear the cart and confirm the monitor resets.
- [ ] Create a payment code, cancel it, and confirm the PUMPE cannot redeem it.
- [ ] Create another code, pay it, and confirm the paid animation and merchant balance.
- [ ] Press **PAY** with an empty receipt, enter a custom amount on the keypad, and complete both One Time and Subscription flows.
- [ ] Create a subscription code, enter it in PUMPE, confirm the amount per day, and verify PIN confirmation creates the subscription.
- [ ] Detach the monitor and confirm the kiosk continues working.
- [ ] Reattach it, tap **S → Rescan Display**, and confirm the idle screen returns.

## Bank Admin Terminal

- [ ] Install **Admin Terminal** with code `4040` and sign in with `Government1234`.
- [ ] Change the key from Controls, confirm the old key is refused and the new one works, and confirm it survives a Bank restart.
- [ ] Add money to an account and confirm the holder is notified and the transaction log matches.
- [ ] Remove more money than an account holds and confirm it is refused.
- [ ] Issue a tax demand, confirm it appears in the holder's BuckApp, that a wrong PIN moves nothing, and that paying it clears the demand.
- [ ] Ban an account and confirm its PUMPE session ends at once and it cannot sign back in. Unban and confirm it works again.
- [ ] Switch account approval on, create a new account, and confirm it waits. Confirm existing accounts are unaffected. Approve it and confirm it works.
- [ ] Send a banner announcement and confirm every PUMPE shows the banner and keeps it in Alerts.
- [ ] Send a full screen announcement and confirm it stays until **Continue**, returns if dismissed by restarting the PUMPE, and that acknowledging on one phone leaves it waiting on another.
- [ ] Run the retired Tax Controller and confirm it points at the Admin Terminal instead of failing.

## Border Controller

- [ ] Enter a temporary visa, confirm a second entry is denied, then use **Exit Territory** and confirm the visa locks even with days remaining.
- [ ] Confirm an overdue temporary visitor can still exit and close the visit.
- [ ] Enter and exit with citizenship, then confirm immediate reuse is blocked by the permanent-code cooldown.
- [ ] Confirm **Change Territory**, **Close**, and caught terminate attempts remain locked until the correct territory-owner PIN is entered.
- [ ] Confirm every approved enter or exit action powers back redstone for exactly five seconds.

## Events

- [ ] Create an event in the future with two ticket types.
- [ ] Confirm PUMPE and Event Kiosk countdowns agree.
- [ ] Buy tickets and confirm stock, revenue, and balance all update once.
- [ ] Validate a ticket, mark it used, then confirm a second scan is blocked.

## Tax and subscriptions

- [ ] Create a daily subscription and advance one in-game day.
- [ ] Confirm exactly one charge and one customer notification.
- [ ] Change the government key, open a tax period, and file a declaration.
- [ ] Underpay once and confirm the PUMPE offers to settle the difference.
- [ ] Issue a State Deposit and verify its audit-history entry.

## Interface

- [ ] Tap buttons on the CCG and Service Kiosk monitors and confirm each press flashes before acting.
- [ ] Open a kiosk payment confirmation with a long description and confirm the whole description wraps instead of being cut to one line.
- [ ] Open the touch keyboard on a PUMPE, a computer, and a monitor. Confirm every key row, **SPACE**, **CANCEL**, and **DONE** are visible and do not overlap.
- [ ] Open the PIN pad on each screen size and confirm all twelve keys and **BACK** stay on screen.
- [ ] Confirm the Bank Server dashboard shows accounts, payments, live CCG games, the internet update status, and the Easy Deployment status.
- [ ] Leave the Event Kiosk, Tax Controller, and Border Controller dashboards open and confirm the clock still blinks while the Bank is queried only every five seconds.

## Failure handling

- [ ] Stop the Bank Server during a client request and confirm a timeout message appears.
- [ ] Restart the Bank Server and sign in again without data loss.
- [ ] Let a payment code expire and confirm no money moves.
- [ ] Disconnect the CCG console during a waiting lobby and confirm the five-minute expiry returns all wagers.
