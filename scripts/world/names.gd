class_name Names
## Invented names for shops, towers and products. Nothing is handed out twice.

const TOWERS := ["Ambrose", "Belvoir", "Calloway", "Dunmore", "Eversham", "Fairlight", "Garrick", "Hollis", "Inverness", "Jessamine", "Kestrel", "Lathrop", "Marchetti", "Northgate", "Okonkwo", "Pemberton", "Quillon", "Rosalind", "Stavros", "Thackeray", "Umberland", "Vasquez", "Whitlock", "Yarrow", "Zelner", "Arcadian", "Brightwater", "Corvane", "Delacroix", "Elmhurst", "Foxglove", "Gallant", "Harrow", "Ironwood", "Juniper", "Kingsley", "Lindqvist", "Montrose", "Nakamura", "Oriel", "Paragon", "Quarrystone", "Redfern", "Sablewood", "Tremaine", "Upland", "Verity", "Wexcombe", "Ximenes", "Yellowtail", "Zephyr", "Alderton", "Bancroft", "Cordova", "Driscoll", "Emberley", "Fontaine", "Greystoke", "Hathaway", "Iverson", "Kowalski", "Lockridge", "Mirabel", "Novak", "Osgood", "Prescott", "Radcliffe", "Santoro", "Tillinghast", "Valmont", "Winterbourne"]
const TSUF := ["Tower", "Building", "Plaza", "House", "Center", "Exchange", "Place", "Court"]
const FIRMS := ["COMET AIR", "GULL & PIKE", "ORBITAL", "BIG MAPLE", "HELIO", "TOPAZ LIFE", "NINE BELLS", "KITEWORKS", "PELICAN MUTUAL", "OAKUM", "LUMEN", "SALTBOX", "TANDEM", "QUILL", "FERROUS", "MOONPIE RADIO", "BRASS OWL", "VOLTA", "PAPERCLIP", "SUNDIAL", "HARPOON", "MAGPIE", "TILT", "NIMBUS", "COPPERTOP", "ZIGGURAT", "PARLOR", "WAVELENGTH", "DOVETAIL", "SIDECAR", "ANVIL", "BOBBIN", "LARIAT", "FATHOM", "GIMLET", "JUBILEE", "KEROSENE", "MARZIPAN", "OSPREY", "PINWHEEL", "RIVULET", "SEXTANT", "TUMBLER", "UMBRA", "VESPER", "WINDLASS", "YODEL", "ZINNIA", "BASALT", "CRICKET"]
const OWNERS := ["Abbott", "Baptiste", "Castellano", "Dvorak", "Eze", "Flores", "Goldfarb", "Haddad", "Ibarra", "Jankowski", "Kapoor", "Lindgren", "Mbeki", "Nguyen", "O'Dowd", "Petrov", "Quigley", "Rahman", "Silva", "Tanaka", "Ueda", "Villanueva", "Wozniak", "Xu", "Yilmaz", "Zamora", "Bianchi", "Cho", "Diallo", "Ferreira", "Gruber", "Horvat", "Ito", "Kamau", "Levin", "Moreau", "Okafor", "Park", "Reyes", "Sato"]
## Every trade: icon, typeface families, what it calls itself, things it sells, names somebody painted by hand, small print, window display.
const TRADES := {
	"cafe": ["cup", "script chunky deco", "Coffee|Cafe|Espresso", "Percolator|Kettle|Mug|Bean|Saucer|Spoon", "The Daily Grind|Brewed Awakening|Grounds for Appeal|Bean There|Deja Brew|Mugshot Coffee|The Last Drop|Perk Up|Espresso Yourself", "REFILLS FREE|HOT & STRONG|OPEN AT FIVE", "cup donut teapot loaf"],
	"bakery": ["loaf", "script chunky slab", "Bakery|Breads|Bakehouse", "Loaf|Crust|Rolling Pin|Oven|Bun|Biscuit", "Knead to Know|Loaf and Learn|Rolling Scones|Flour Power|The Upper Crust|Rise & Shine|Against the Grain|Scone Age|Bun Intended", "WARM SINCE 4 AM|FRESH DAILY|YESTERDAY'S HALF PRICE", "loaf donut egg cup"],
	"donut": ["donut", "chunky script pop", "Donuts|Doughnuts", "Sprinkle|Cruller|Glaze|Fritter|Dozen", "Mister Donut-Hole|Holey Moley|Glaze of Glory|Dough Re Mi|Sprinkle Theory|The Hole Truth|Go Nuts", "BAKER'S DOZEN|24 HOURS|POLICE WELCOME", "donut cup donut lolly"],
	"pizza": ["pizza", "script pop chunky", "Pizza|Pizzeria|Slices", "Oven|Olive|Pepperoni|Crust|Slice", "Slice of Life|Pie in the Sky|Crust Me|The Big Cheese|Pizza My Heart|Upper Slice|Dough Boys|Leaning Tower of Pizza", "BY THE SLICE|COAL OVEN|WE DELIVER UP", "pizza cheese pizza wine"],
	"burger": ["burger", "chunky pop speed", "Burgers|Grill|Patties", "Patty|Pickle|Griddle|Bun|Spatula", "Bun & Done|The Hungry I-Beam|Grill Power|Smash Hit Burgers|Frying Saucer|Stack Attack|Well Done!", "ADD CHEESE|DOUBLE DECKERS|FRIES INCLUDED", "burger shaker fork burger"],
	"noodles": ["bowl", "pop tech chunky", "Noodles|Ramen|Dumplings", "Ladle|Chopstick|Dumpling|Broth|Wok", "Wok This Way|Pho Real|Ramen Empire|Oodles|Use Your Noodle|Udon Know Me|Broth & Brothers|Bao Down", "HAND PULLED|SLURPING ENCOURAGED|OPEN LATE", "bowl teapot bowl sushi"],
	"sushi": ["sushi", "speed tech pop", "Sushi|Rolls", "Salmon|Wasabi|Tuna|Bento", "Soy Division|Roll With It|The Raw Deal|Maki My Day|Wasabi Alley", "FRESH OFF THE BOAT|OMAKASE", "sushi fish sushi teapot"],
	"taco": ["taco", "pop west chunky", "Tacos|Taqueria|Burritos", "Tortilla|Pepper|Salsa|Avocado|Lime", "Juan in a Million|Shell Shock|Guac Star|Holy Mole|Salsa Verdict|Nacho Business", "HOT. HOTTER. SORRY.|AL PASTOR|TUESDAYS TOO", "taco cactus taco martini"],
	"icecream": ["cone", "chunky script pop", "Ice Cream|Gelato|Sundaes", "Scoop|Sprinkle|Cherry|Wafer|Sundae", "Melt Down|Sundae School|The Big Chill|Cone Ranger|Scoop Troop|Float On|Brain Freeze", "41 FLAVORS|TRY THE BLUE ONE|OPEN ALL WINTER", "cone lolly shaker cone"],
	"deli": ["sandwich", "slab script pop", "Deli|Delicatessen|Sandwiches", "Pickle|Rye|Pastrami|Mustard|Bagel", "Lox Smith|Rye Not|Between the Breads|Schmear Campaign|Bagel Ran|Hold the Mayo|The Big Pickle", "TAKE A NUMBER|PILED HIGH|SINCE 1919", "sandwich cheese ham loaf"],
	"diner": ["fork", "deco script speed", "Diner|Luncheonette|Lunch", "Skillet|Waffle|Counter|Hash Brown|Omelet", "The Good Egg|Midnight Pancakes|Blue Plate|Oh Crepe|Flipping Good|Over Easy|The Bottomless Cup|Pocket Aces Diner", "BREAKFAST ALL NIGHT|EAT HERE|PIE", "egg cup burger shaker"],
	"fish": ["fish", "hand chunky slab", "Fish|Seafood|Oysters", "Haddock|Oyster|Mackerel|Trawler|Lobster", "The Codfather|Plaice to Be|Fishful Thinking|Off the Hook|Oh My Cod|For Goodness Hake|Something Fishy", "CAUGHT TODAY|ON ICE|WE SHUCK", "fish anchor fish drop"],
	"butcher": ["ham", "slab west chunky", "Meats|Butcher|Chops", "Cleaver|Chop|Brisket|Sausage", "Nice to Meat You|Prime Time Meats|The Chopping Block|Chop Chop|High Steaks|Meat Me Here", "AGED 28 DAYS|BONES FOR DOGS|ALL CUTS", "ham drumstick ham egg"],
	"chicken": ["drumstick", "pop chunky west", "Chicken|Wings|Rotisserie", "Rooster|Wing|Drumstick|Feather", "Wing Commander|The Pecking Order|Winner Winner|The Cluck Stops Here|Birds of a Feather", "HOT FROM THE SPIT|BY THE BUCKET", "drumstick egg drumstick fork"],
	"grocer": ["apple", "script hand chunky", "Produce|Grocery|Greengrocer|Market", "Radish|Melon|Turnip|Pear|Basket|Cabbage", "Lettuce Eat|Melon Collie|Basil Instinct|Beet Street|Peas & Quiet|Lucky Radish|Turnip the Volume|Fresh Start", "RIPE NOW|BY THE CRATE|PLEASE SQUEEZE GENTLY", "apple leaf egg apple"],
	"cheese": ["cheese", "script slab chunky", "Cheese|Fromagerie", "Cheddar|Wheel|Rind|Gouda", "Grate Expectations|Holey Cheese|Brie Mine|Curd on the Street|The Big Wheel", "SMELLS FINE TO US|200 KINDS", "cheese wine cheese loaf"],
	"wine": ["wine", "script gilt deco", "Wines|Vintners|Cellar", "Cork|Barrel|Vine|Bottle|Goblet", "Planet of the Grapes|Grape Expectations|Pour Decisions|Vine & Dandy|The Cork Report", "TASTINGS THURSDAY|BY THE GLASS", "wine cheese wine leaf"],
	"cocktails": ["martini", "deco script gilt", "Cocktails|Lounge|Bar", "Olive|Shaker|Twist|Swizzle|Barstool", "Tequila Mockingbird|Gin & Bear It|Second Round|Velvet Hammer|The Olive Branch|Shaken Street", "OPEN LATE|LADIES & GENTS|NO SINGING BEFORE 9", "martini moon wine star"],
	"pub": ["mug", "spook slab west gilt", "Alehouse|Tavern|Pub|Taproom", "Barrel|Tankard|Badger|Anchor|Boar|Elbow", "Wish You Were Beer|Hops & Dreams|The Leaky Tap|The Ninth Pint|The Thirsty Gull|The Brass Elbow", "DARTS|COLD ALE|LIVE FIDDLE FRIDAYS", "mug crown mug note"],
	"tea": ["teapot", "script gilt deco", "Teas|Tea Room|Tea House", "Teapot|Leaf|Doily|Teacup|Whistle", "Tea Rex|Steep Street|Leaf It to Us|The Tipsy Kettle|Casual Tea|Hot Water Bothered", "PINKIES OPTIONAL|LOOSE LEAF", "teapot cup leaf teapot"],
	"candy": ["lolly", "chunky pop script", "Candy|Sweets|Chocolates", "Gumdrop|Toffee|Jawbreaker|Taffy|Licorice", "Sugar Rushmore|Sweet Nothings|Gum's the Word|The Sweet Tooth|Lolly Gag|Mint Condition", "PENNY CANDY|FIVE CENTS & UP|TELL YOUR DENTIST", "lolly heart lolly cone"],
	"juice": ["shaker", "chunky speed pop", "Juice|Shakes|Smoothies", "Straw|Blender|Mango|Papaya|Pulp", "Milkshake Street|Liquid Assets|Pulp Friction|Squeeze Play|The Last Straw|Shake a Leg", "THICK ONES|EXTRA PULP", "shaker apple shaker sun"],
	"kebab": ["flame", "pop west hand", "Kebabs|Falafel|Shawarma", "Skewer|Pita|Ember|Tahini|Fig", "Pita Pan|Skewer or Later|Kebab's Your Uncle|Wrap Battle|Spit & Polish|Grain of Truth", "OPEN 'TIL 4|EXTRA SAUCE", "flame drumstick leaf flame"],
	"barber": ["scissors", "slab west script", "Barber|Shaves|Haircuts", "Razor|Clipper|Whisker|Sideburn|Mustache", "Barber Seville|Shear Delight|Hair Force One|A Cut Above|Short Cuts|Clip Joint|The Close Shave", "WALK-INS|HOT TOWEL|NO MOHAWKS. FINE, MOHAWKS.", "scissors comb scissors comb"],
	"salon": ["dryer", "script deco chunky", "Salon|Beauty|Hair", "Curl|Bob|Ringlet|Bouffant|Mirror", "Curl Up & Dye|Shear Genius|Hair Today|Blown Away|Hairway Robbery|Permanent Solution|The Mane Event", "WASH & SET|BIG HAIR WELCOME", "dryer comb heart dryer"],
	"tailor": ["spool", "script gilt slab", "Tailor|Alterations|Fabrics", "Thimble|Bobbin|Button|Needle|Cuff", "Sew What|Suit Yourself|Hem & Haw|A Stitch in Time|Material World|Tan Your Hide|The Mad Hemmer", "WHILE YOU WAIT|CAPES BY REQUEST|INVISIBLE MENDING", "spool shirt button dress"],
	"shoes": ["boot", "script speed slab", "Shoes|Boots|Cobbler", "Lace|Heel|Loafer|Sole|Shoehorn", "Sole Mates|Boot Camp|Arch Rivals|Well Heeled|If the Shoe Fits|Sole Searching|Lace & Order", "RESOLED WHILE YOU HOP|SIZES 1 TO 22", "boot heel boot heel"],
	"hats": ["hat", "deco gilt script", "Hats|Millinery|Caps", "Fedora|Bowler|Beret|Brim|Feather", "Fez Dispenser|Hat Trick|Brim & Proper|Cap in Hand|Old Hat|Heads Up|Mad About Hats", "BLOCKED & BRUSHED|HOLD ON TO YOURS", "hat hat crown hat"],
	"clothes": ["shirt", "script deco tech", "Clothing|Fashions|Outfitters", "Lapel|Trouser|Cardigan|Waistcoat|Sock", "Jean Therapy|Cat's Pajamas|Moth & Moon|Blouse Trap|Vested Interest|Frock & Roll|Dress to Express", "TWO FOR ONE|NEW THIS WEEK|LOUD SHIRTS", "dress shirt dress hat"],
	"jeweler": ["gem", "gilt deco script", "Jewelers|Diamonds|Gems", "Ruby|Locket|Opal|Garnet|Pearl", "Rock Solid|Karat Top|All That Glitters|Ring Leader|Carats & Sticks|Set in Stone", "THREE ALARMS, FOLKS|WE BUY GOLD", "gem ring gem crown"],
	"watches": ["clock", "gilt slab deco", "Watches|Clocks|Watchmaker", "Cuckoo|Pendulum|Mainspring|Sundial|Minute", "Watch This Space|Wind-Up Merchant|About Time|The Big Hand|Tick Tock Doc|Second Hand Watches", "RIGHT TWICE A DAY|REPAIRS", "clock clock gem clock"],
	"books": ["book", "slab hand gilt", "Books|Bookshop|Used Books", "Bookmark|Chapter|Footnote|Inkpot|Page", "Book Nook|Shelf Life|Novel Idea|Turn the Page|Cover to Cover|Prose & Cons|The Dog-Eared Page|The Plot Thickens", "NO SPOILERS|FLOOR TO CEILING|QUIET PLEASE", "book owl book lamp"],
	"comics": ["bubble", "pop chunky tech", "Comics|Funnies|Back Issues", "Panel|Cape|Cliffhanger|Sidekick|Balloon", "Panel Discussion|Kapow Comics|Secret Identity|Issue One|The Splash Page|To Be Continued|Origin Story", "NEW EVERY WEDNESDAY|BAGGED & BOARDED", "bubble robot bolt rocket"],
	"records": ["vinyl", "deco chunky tech", "Records|Vinyl|Discs", "Needle|Turntable|Platter|Encore|B-Side", "Vinyl Resting Place|Groove Yard|Off the Record|Drop the Needle|Side B|For the Record|Broken Record", "45s 33s 78s|LISTEN FIRST", "vinyl note vinyl guitar"],
	"music": ["guitar", "script west deco", "Music|Guitars|Pianos", "Banjo|Tuba|Metronome|Fiddle|Drumstick", "Fret Not|Treble Maker|High Strung|Strum Luck|Minor Key Pianos|Sharp & Flat|Band Practice", "PLEASE DO PLAY THAT ONE|LESSONS UPSTAIRS", "guitar note guitar vinyl"],
	"camera": ["camera", "tech deco slab", "Cameras|Photo|Portraits", "Shutter|Lens|Flashbulb|Tripod|Negative", "Shutter Street|Say Cheese|Flash in the Pan|Focus Pocus|Snap Judgment|Over Exposed", "ONE HOUR PRINTS|PASSPORTS|BLURS EXPLAINED", "camera film camera bulb"],
	"toys": ["robot", "chunky pop tech", "Toys|Games|Hobbies", "Marble|Yo-Yo|Robot|Kite|Spinning Top", "Toy Boat Toy Boat|Tin Soldier Toys|Playing for Keeps|Marbles Found|Wind-Up Alley|Batteries Extra", "GROWN-UPS ALLOWED|NOW WITH LASERS", "robot rocket dice robot"],
	"arcade": ["invader", "tech pop chunky", "Arcade|Games|Pinball", "Joystick|Flipper|Token|Pixel|Tilt", "Insert Coin|High Score|Extra Life|Game Over Easy|Button Mashers|Level Nine", "25 CENTS|PLAYER TWO WANTED", "invader rocket invader dice"],
	"pharmacy": ["mortar", "slab deco script", "Pharmacy|Drugstore|Apothecary", "Remedy|Tonic|Lozenge|Beaker|Balm", "Owl Drug|The Pill Box|Cough It Up|Bitter Pill|Spoonful Drugs|Take Two", "SODA FOUNTAIN|CAPE RASH CREAM|OPEN SUNDAYS", "mortar pill drop pill"],
	"dentist": ["tooth", "chunky slab script", "Dentist|Dental|Dentures", "Molar|Bicuspid|Crown|Floss", "Tooth Fairly|Open Wide|Brace Yourself|The Tooth Hurts|Crown & Bridge|Drill Team", "PAINLESS, MOSTLY|WALK IN, FLOAT OUT", "tooth tooth heart tooth"],
	"optician": ["glasses", "deco tech slab", "Optical|Eyeglasses|Spectacles", "Monocle|Lens|Bifocal|Iris", "Spex Appeal|Eye Spy Optical|Seeing Is Believing|Site for Sore Eyes|Second Sight|Clear as Day", "CAN YOU READ THIS|DISGUISES IN STOCK", "glasses eye glasses eye"],
	"pets": ["paw", "chunky hand script", "Pets|Pet Supply|Grooming", "Whisker|Beagle|Hamster|Parakeet|Collar", "Paws & Reflect|Fur Real|The Cat's Meow|Hairy Business|Fins & Needles|Get Stuffed", "KITTENS INSIDE|PARROT IS NOT FOR SALE", "cat paw fish cat"],
	"florist": ["flower", "script hand gilt", "Florist|Flowers|Bouquets", "Tulip|Daisy|Petal|Marigold|Orchid", "Floral & Hardy|Petal Pushers|The Bloom Room|Thorn to Be Wild|Daisy Chain|Budding Genius", "SAY SORRY PROPERLY|FRESH CUT", "flower leaf flower heart"],
	"plants": ["cactus", "hand west chunky", "Plants|Nursery|Cacti", "Fern|Succulent|Trowel|Seedling|Watering Can", "Aloe There|Prickly Pair|Leaf Me Alone|Wet Your Plants|Fern & Fern|Rooted", "HARD TO KILL|FREE ADVICE", "cactus leaf cactus sun"],
	"hardware": ["hammer", "slab stencil pop", "Hardware|Tools|Supply", "Hammer|Sprocket|Toolbox|Hinge|Rivet", "The Loose Screw|Hammer Down|Hinge Benefits|Nail It|Pane in the Glass|Nuts, Bolts & Pie", "IF WE DON'T HAVE IT, MAKE IT|KEYS CUT", "hammer wrench brush bulb"],
	"locks": ["key", "slab stencil gilt", "Locksmith|Locks & Keys|Safes", "Latch|Padlock|Keyhole|Deadbolt", "Low-Key Locks|Surelock Homes|The Missing Key|Bolt from the Blue|Key Moments|Under Lock & Kelly", "LOCKED OUT? KNOCK|24 HOURS", "key key coin key"],
	"paint": ["brush", "hand chunky pop", "Paints|Art Supply|Wallpaper", "Palette|Primer|Easel|Bristle|Swatch", "Brush with Fame|Hue & Cry|Primer Time|Drip Dry Paints|The Second Coat|Color Me Impressed", "WET|EVERY COLOR BUT ONE", "palette brush pencil brush"],
	"lighting": ["bulb", "deco tech script", "Lighting|Lamps|Electric", "Filament|Lantern|Lampshade|Switch|Candle", "Lamp Post Office|Watt's Up|Bright Ideas|Current Affairs|Let There Be Lamps|Light Headed", "PLEASE TURN OFF WHEN LEAVING|REWIRING", "bulb lamp bulb lamp"],
	"bikes": ["bike", "speed script tech", "Cycles|Bikes|Bicycles", "Spoke|Sprocket|Saddle|Pedal|Bell", "Second Wind Cycles|Penny Farthing|Spokes Person|Wheel Meet Again|Chain Reaction|Two Tired", "FLATS FIXED|BELLS & WHISTLES", "bike wrench bike wrench"],
	"garage": ["wrench", "stencil speed slab", "Garage|Motors|Auto Repair", "Piston|Gasket|Carburetor|Hubcap|Spark Plug", "Tin Lizzie Garage|Brake Dance|Body Shop Quartet|Exhausted Motors|The Dipstick|Grease Monkey Motors", "THROWN CARS OUR SPECIALTY|OIL $5|TOW", "car wrench car wrench"],
	"laundry": ["washer", "chunky script speed", "Laundry|Dry Cleaning|Laundromat", "Sock|Bubble|Washboard|Clothespin|Suds", "Suds Law|The Lost Sock|Clean Getaway|Soap Opera|Bubble Trouble|Rinse Cycle|Pressed for Time", "CAPES $4|SHIRTS BY FIVE", "washer shirt washer shirt"],
	"gym": ["dumbbell", "stencil slab speed", "Gym|Boxing|Athletics", "Barbell|Speed Bag|Bicep|Jump Rope", "The Heavy Bag|Iron Will|Flex Appeal|The Punch Line Gym|Pull Yourself Together|Dumb Bell's", "FIRST ROUND FREE|LEG DAY DAILY", "dumbbell glove dumbbell glove"],
	"travel": ["suitcase", "speed deco script", "Travel|Luggage|Tours", "Passport|Steamer Trunk|Postcard|Compass", "Wish You Were Here|Plane & Simple|Get Lost Travel|Anywhere But Here|Fly By Night|Case Closed Luggage", "ONE WAY OR ROUND TRIP|SEE TAMARACK!", "plane suitcase plane sun"],
	"furniture": ["chair", "slab deco script", "Furniture|Sofas|Mattresses", "Armchair|Footstool|Ottoman|Cushion|Drawer", "Sofa So Good|Chair Apparent|Table Manners|Cane & Able|Recline & Fall|The Comfy Corner", "SIT DOWN, STAY A WHILE|DELIVERED BY STRONG MEN", "chair lamp chair vase"],
	"antiques": ["vase", "gilt west spook", "Antiques|Curios|Oddities", "Gramophone|Candelabra|Typewriter|Teaspoon|Heirloom", "Past Tense|Junk & Disorderly|Second Chance|Attic Attack|Once Upon a Thing|The Dusty Shelf", "SOME HAUNTED|MAKE AN OFFER", "vase lamp clock chair"],
	"pawn": ["pawn", "slab stencil tech", "Pawn|Loans|Buy & Sell", "Trumpet|Trophy|Ticket|Bargain", "Hock This Way|Easy Come|Pawn to King Four|Finders Sellers|What's It Worth", "CASH TODAY|NO QUESTIONS, ONE FORM", "guitar tv coin camera"],
	"tattoo": ["anchor", "spook west hand", "Tattoo|Tattoos|Ink", "Needle|Dagger|Swallow|Mermaid", "Ink About It|Skin Deep|The Needle's Eye|Sink or Ink|Drawn to You|Mom's Tattoo", "SPELLING CHECKED|IT ONLY HURTS NOW", "heart skull anchor heart"],
	"umbrellas": ["umbrella", "script deco gilt", "Umbrellas|Rainwear|Galoshes", "Puddle|Galosh|Drizzle|Parasol", "Umbrella Street|Brolly Good|For a Rainy Day|Under Cover|Rain or Shine", "IT'LL RAIN EVENTUALLY|TURNED OUTSIDE IN", "umbrella drop umbrella boot"],
	"psychic": ["crystal", "spook deco script", "Psychic|Fortunes|Palmistry", "Tarot|Oracle|Omen|Comet|Tea Leaf", "Happy Medium|Crystal Clear|Small Fortune|The Third Eye|I See You Coming|Madame Zelda", "WE KNEW YOU'D READ THIS|WALK-INS EXPECTED", "crystal moon eye star"],
	"stationery": ["pencil", "hand slab script", "Stationery|Printing|Office Supply", "Envelope|Paperclip|Ink Blot|Typewriter|Stamp", "Paper Cuts|Stationary Stationery|Write On|Stamp of Approval|The Ink Well|Pencil Me In|Carbon Copy", "COPIES 5c 5c 5c|FAX!", "pencil envelope book pencil"],
	"repair": ["tv", "tech deco pop", "TV & Radio|Repairs|Electronics", "Antenna|Vacuum Tube|Dial|Static|Fuse", "Radio Shed|Dead Air Radio|Turn It Off & On|The Fuse Box|Fix It Again|Good Reception", "WE THUMP IT FOR YOU|COLOR SETS", "tv radio tv radio"],
	"sports": ["tennis", "speed slab pop", "Sporting Goods|Sports|Athletics", "Racket|Mitt|Pennant|Whistle|Cleat", "The Merchant of Tennis|Good Sports|Racket Science|Ball Park Figure|Love Fifteen", "RAVENS JERSEYS|SECOND PLACE TROPHIES", "tennis glove pin tennis"],
	"office": ["scales", "gilt slab deco", "Law Offices|Accountants|Insurance|Notary", "Ledger|Gavel|Affidavit|Clause", "Sue & Settle|Taxing Times|Count On Us|The Fine Print|Objection Sustained", "HERO DAMAGE CLAIMS|SECOND FLOOR|BY APPOINTMENT", "scales envelope coin book"],
}
const ADJ := "Crooked|Velvet|Golden|Lucky|Sleepy|Howling|Rusty|Midnight|Electric|Copper|Blue|Scarlet|Tiny|Grand|Little|Flying|Laughing|Whistling|Dancing|Silver|Jolly|Thirsty|Hungry|Wandering|Polka Dot|Paper|Marble|Emerald|Sunny|Stormy|Windy|Cosmic|Atomic|Turbo|Royal|Humble|Honest|Secret|Hidden|Upside-Down|Backwards|Left-Handed|Red|Green|Yellow|Purple|Orange|Peppermint|Checkered|Striped|Dizzy|Noble|Merry|Restless|Famous|Original|Eleventh|Last|Big|Long|Short|Broken|Quiet|Loud|Singing|Talking|Winking|Barefoot|Runaway|Harbor|Riverside|Uptown|Rooftop|Friendly|Daring|Mighty|Curious|Wooden|Brass|Iron"
const FIRST := "Rosa|Gus|Mabel|Otis|Lena|Sal|Winnie|Hector|Dot|Amir|Birdie|Cleo|Desmond|Effie|Fitz|Greta|Hugo|Ines|Jasper|Kiki|Leroy|Mona|Nico|Olga|Percy|Queenie|Rufus|Sunita|Theo|Uma|Vito|Wanda|Yuki|Ziggy|Bao|Carmen|Dmitri|Esther|Farid|Gloria|Hattie|Ivan|Joon|Kwame|Lupe|Marta|Nell|Omar|Pearl|Rosco|Stella|Tito|Ursula|Vera|Walt|Zora"
const TITLE := "Uncle|Aunt|Mama|Papa|Doc|Captain|Big|Little|Miss|Cousin|Grandma|Professor|Old Man|Lady|Fast|Honest"
const KIN := "Sons|Daughters|Cousins|Nephews|Granddaughter|Twins|Company|Friends|Nieces|Brothers|Sisters|Dog|Son|Daughter"
const SPOT := "Palace|Hut|Barn|World|Kingdom|Depot|Corner|Parade|Alley|Junction|Emporium|Room|House|Works|Stop|Shack|Bazaar|Express|Exchange|Center|Cabin|Club|Garden|Island"
const HOTELS := ["Hotel Opal", "The Gander", "Hotel Mira", "Seafarer Inn", "The Marquis", "Hotel Comet", "Palisade", "The Nightcap", "Hotel Fern", "The Waverley", "Hotel Tango", "The Almanac", "The Pillow", "Hotel Sonata", "The Lantern", "Hotel Zero", "The Swan", "Hotel Orion", "The Ferryman", "Hotel Mango", "The Knocker", "Hotel Violet", "The Owl", "Hotel Paloma", "The Domino", "Hotel Bolero", "The Heron", "Hotel Astro"]
## Lantern Row: names in lights, and what goes on inside.
const NEON := [["Noodles", "bowl"], ["Arcadia", "invader"], ["Jazz", "note"], ["Bowl-O-Rama", "pin"], ["Dance", "star"], ["Tacos", "taco"], ["24 Hours", "clock"], ["Cinema", "film"], ["Karaoke", "note"], ["Billiards", "disc"], ["Sushi", "sushi"], ["Live!", "guitar"], ["Diner", "fork"], ["Cocktails", "martini"], ["Palace", "crown"], ["Roxy", "star"], ["Orpheum", "mask"], ["Starlite", "star"], ["Moonbeam", "moon"], ["Rialto", "mask"], ["Empire", "crown"], ["Bijou", "gem"], ["Trocadero", "martini"], ["Zanzibar", "sun"], ["Pinball", "atom"], ["Magic", "hat"], ["Comedy", "mask"], ["Tea House", "teapot"], ["Flamingo", "gull"], ["Lucky 7", "dice"], ["Bongo", "note"], ["Casbah", "moon"], ["Electric Eel", "bolt"], ["Tiki", "flame"], ["The Lobster", "fish"], ["Rocket Room", "rocket"], ["Go-Go", "heart"], ["Pagoda", "bowl"], ["Skylark", "gull"], ["Copper Cat", "cat"], ["Swing", "note"], ["Mambo", "heart"], ["Blue Note Bar", "note"], ["Stardust", "spark"], ["Oasis", "cactus"], ["Dragon", "flame"], ["Hot Dogs", "flame"], ["Java Joe", "cup"], ["Carnival", "balloon"], ["Vaudeville", "mask"], ["Oyster Bar", "fish"], ["Night Owl", "owl"], ["Queen Bee", "crown"], ["Fortune", "crystal"], ["Lunar", "moon"], ["Discoteca", "disc"], ["Snooker", "disc"], ["Paradise", "sun"], ["Blizzard", "snow"], ["Volcano", "flame"]]
## Billboards: headline, small print, picture. Colours and layout are drawn fresh each time.
const ADS := [["Fizz-O!", "DRINK THE NOISE", "drop"], ["Comet Air", "METRO TO ANYWHERE", "plane"], ["Big Maple", "SYRUP. JUST SYRUP.", "leaf"], ["Dr. Molar", "SMILE, METRO!", "tooth"], ["Knuckle Soap", "GETS THE CITY OFF", "glove"], ["The Daily Star", "FIRST WITH THE FACTS", "star"], ["Orbit Gum", "CHEW HIGHER", "atom"], ["Volta", "BATTERIES INCLUDED", "bolt"], ["Hats by Haddad", "KEEP YOURS ON", "hat"], ["Sleepwell", "MATTRESS KINGDOM", "moon"], ["Neon Noodle", "OPEN LATER THAN YOU", "bowl"], ["Ravens Football", "FRIDAYS IN TAMARACK", "raven"], ["Topaz Life", "INSURED AGAINST ROBOTS", "robot"], ["Gill's Chowder", "NOW WITH CLAMS", "fish"], ["Zoom Shoes", "ALMOST AS FAST", "boot"], ["Pow! Popcorn", "HEAR IT FROM SPACE", "burst"], ["Moonpie Radio", "104.5 ALL NIGHT", "radio"], ["Cape & Co.", "WRINKLE FREE AT MACH 2", "shirt"], ["Gander Gin", "HONK RESPONSIBLY", "martini"], ["Cloud Nine", "TOWELS FOR GIANTS", "washer"], ["Tock", "THE LOUD WATCH", "clock"], ["Mammoth Ice", "COOLER THAN COOL", "snow"], ["Halfway Diner", "YOU'RE NOT THERE YET", "fork"], ["Bright & Early", "COFFEE FOR LIARS", "cup"], ["Metro Zoo", "THE OTTER IS BACK", "paw"], ["Squeak", "SHOE POLISH", "boot"], ["Kiteworks", "GO FLY ONE", "rocket"], ["Sundial Motors", "NOW IN FOUR COLORS", "car"], ["Tater Titan", "CHIPS THAT FIGHT BACK", "flame"], ["Pigeon Post", "MOSTLY ARRIVES", "envelope"], ["Marrow Farm", "MILK WITH OPINIONS", "drop"], ["Umbra Shades", "LOOK MYSTERIOUS", "glasses"], ["Bongo Beans", "WAKE THE BLOCK", "cup"], ["Metro Lotto", "SOMEBODY HAS TO", "coin"], ["Violet Hour", "PERFUME & TROUBLE", "flower"], ["Wobble", "THE GELATIN DESSERT", "cone"], ["Iron Ida's", "PROTEIN PANCAKES", "dumbbell"], ["Seafoam Cruises", "LEAVE. PLEASE.", "anchor"], ["Hush Puppy Movers", "PIANOS OUR PLEASURE", "note"], ["Ping!", "PHONES THAT LISTEN", "bubble"], ["Cobb Field Tours", "SEE METRO FROM ABOVE", "balloon"], ["Skywatch", "SEE A HERO? WAVE.", "eye"], ["Grandma Dot's", "HOT SAUCE", "flame"], ["Museum of Tomorrow", "OPEN YESTERDAY", "atom"], ["City Savings", "ROB SOMEONE ELSE", "coin"], ["Brickhouse", "BREAD YOU CAN BUILD ON", "loaf"], ["Whiskers", "CATS PREFER SILENCE", "cat"], ["Paperclip Temps", "WE HOLD IT TOGETHER", "pencil"], ["Night Owl Taxi", "WHO? YOU.", "owl"], ["Pucker Up", "THE SOUREST LOLLY", "lolly"], ["Lumen Bulbs", "HAVE AN IDEA", "bulb"], ["Tamarack Pines", "TREES, DELIVERED", "leaf"], ["Doom Free Dental", "NO VILLAINS ON STAFF", "tooth"], ["Rumpus Root Beer", "SODA WITH A PAST", "mug"], ["Trombone Ltd.", "SLIDE INTO SPRING", "note"], ["Helio Tan", "CARRY SOME SUNSHINE", "sun"], ["Fathom Fish Sticks", "STRAIGHT FROM THE STICK", "fish"], ["Yodel Mints", "ECHO FRESH", "spark"], ["Anvil Luggage", "DROP IT. GO ON.", "suitcase"], ["Harpoon Hot Dogs", "ONE FOOT LONG, PROUD", "flame"], ["Jubilee Fireworks", "STAND BACK", "burst"], ["Magpie Vault", "WE LIKE SHINY THINGS", "gem"], ["The Drum", "SOLD OUT SATURDAY", "guitar"], ["Wavelength", "TUNE IN, SIT DOWN", "tv"], ["Tilt Pinball", "SHAKE NOTHING", "dice"], ["Lariat Jeans", "BUILT FOR FALLING", "cactus"], ["Dovetail", "FURNITURE FOR LIFE", "chair"], ["Metro Library", "IT'S FREE. READ.", "book"], ["Zinnia Seeds", "PLANT A RIOT", "flower"], ["Speedy Glass", "WINDOWS BY MORNING", "square"]]
const ADW := [["%s Cola", "THE %s ONE", "drop"], ["%s Oats", "BREAKFAST OF THE %s", "sun"], ["%s Tires", "FOR THE %s ROAD", "ring"], ["%s Radio", "THE %s STATION", "radio"], ["%s Boots", "FOR %s FEET", "boot"], ["%s Crackers", "A %s SNACK", "square"], ["%s Paint", "THE %s COAT", "brush"], ["%s Airways", "THE %s WAY UP", "plane"], ["%s Pickles", "THE %s CRUNCH", "leaf"], ["%s Watches", "THE %s HOUR", "clock"], ["%s Ale", "FOR %s NIGHTS", "mug"], ["%s Circus", "THE %s SHOW ON EARTH", "balloon"], ["%s Pianos", "THE %s NOTE", "note"], ["%s Records", "THE %s SOUND", "vinyl"], ["%s Pictures", "A %s MOVIE EVENT", "film"]]
const MOTTO := ["Metro City|KEEP LOOKING UP", "Up, Up|AND ON TIME FOR WORK", "Somebody|SAVED THIS WALL", "Be Kind|OR LEAVE TOWN", "This Block|HAS A HERO", "Halden River|SWIM AT YOUR OWN PLOT", "Lost Cat|ANSWERS TO THUNDER", "Hello|FROM THE NINTH FLOOR", "Good Morning|METRO", "Stay Weird|LANTERN ROW", "Home|OF THE BIG SANDWICH", "Look Up|NO, HIGHER", "We Rebuilt|THIS TWICE", "Dream|BIGGER THAN RENT", "Read|MORE COMICS", "Love|THY NEIGHBORHOOD", "Eat|YOUR VEGETABLES", "Tomorrow|IS A NICE PLACE", "Music|SAVED THIS CORNER", "Thank You|NIGHT SHIFT", "Not Today|DOOM ROBOT", "City of|MANY SANDWICHES", "Fly Safe|LITTLE GULLS", "The Moon|SEES YOU TOO"]

var used := {}
var _rng := RandomNumberGenerator.new()
var _bags := {}


func _init() -> void:
	_rng.seed = 5150


func _any(list: String) -> String:
	var a := list.split("|"); return a[_rng.randi() % a.size()]


## Next unused entry from a list, shuffled once.
func _next(key: String, src: Array) -> Variant:
	if not _bags.has(key):
		var a := src.duplicate()
		for i in range(a.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i); var t: Variant = a[i]; a[i] = a[j]; a[j] = t
		_bags[key] = a
	return (_bags[key] as Array).pop_back()


func _fresh(make: Callable) -> String:
	for i in 400:
		var t: String = make.call()
		if not used.has(t):
			used[t] = true
			return t
	var n := "No. %d" % (used.size() + 100); used[n] = true
	return n


## One of what a shop sells, for names like "Sandwich Garden".
static func single(word: String) -> String:
	if not word.ends_with("s") or word.ends_with("ss") or "&" in word: return word
	if word in ["Eyeglasses", "Spectacles", "Sporting Goods", "Electronics", "Athletics", "Funnies"]: return word      # always plural
	for e: String in ["ches", "shes", "sses", "xes"]: if word.ends_with(e): return word.left(-2)
	if word.ends_with("ies") and not word in ["Smoothies", "Cookies", "Pies", "Movies"]: return word.left(-3) + "y"
	return word.left(-1)


## A shop: name, the small words above it (lead) and the big ones (main), trade, icon, lettering families, small print and window display.
func shop(trade := "") -> Dictionary:
	if trade == "":
		var a: Variant = _next("trades", TRADES.keys())
		if a == null: _bags.erase("trades"); a = _next("trades", TRADES.keys())
		trade = a
	var t: Array = TRADES[trade]; var lead := ""; var main := ""; var pun: Variant = _next("shop " + trade, Array((t[4] as String).split("|")))
	if pun != null and not used.has(pun) and _rng.randf() < .8: main = pun; used[pun] = true
	else:
		for i in 60:
			var word := _any(t[2]); var thing := _any(t[3]); var one := single(word)
			match _rng.randi() % 9:
				0, 1: lead = "The"; main = "%s %s" % [_any(ADJ), thing]
				2: lead = "%s %s's" % [_any(TITLE), _any(FIRST)]; main = word
				3: lead = "%s & %s" % [OWNERS[_rng.randi() % OWNERS.size()], _any(KIN)]; main = word
				4: lead = _any(FIRST) + "'s"; main = "%s %s" % [_any(ADJ), thing]
				5: lead = ""; main = "%s & %s" % [thing, _any(t[3])]
				6: lead = _any(ADJ); main = "%s %s" % [one, _any(SPOT)]
				7: lead = ""; main = "%s %s" % [_any(ADJ), word]
				8: lead = "%s Street" % _any("Fourth|Ninth|Canal|Harbor|Orchard|Mercer|Dock|Lantern|Founders|Halden|Fulton|Bell|Pearl|Union|Garrick|Tanner"); main = "%s %s" % [one, _any(SPOT)]
			var words := main.split(" ")
			if words.size() > 2 and words[0] == words[-1]: continue        # not "Bean & Bean"
			var full := (lead + " " + main).strip_edges()
			if not used.has(full) and not used.has(main): used[full] = true; break
	return {"name": (lead + " " + main).strip_edges(), "lead": lead, "main": main, "trade": trade, "icon": t[0], "tags": t[1], "word": _any(t[2]), "line": _any(t[5]), "show": (t[6] as String).split(" ")}


## A shop whose name is already settled.
func own(trade: String, nm: String, lead := "", line := "") -> Dictionary:
	var t: Array = TRADES[trade]; used[nm] = true
	return {"name": (lead + " " + nm).strip_edges(), "lead": lead, "main": nm, "trade": trade, "icon": t[0], "tags": t[1], "word": _any(t[2]), "line": line if line != "" else _any(t[5]), "show": (t[6] as String).split(" ")}


func tower() -> String:
	var a: Variant = _next("towers", TOWERS)
	if a != null: return _fresh(func() -> String: return "%s %s" % [a, TSUF[_rng.randi() % TSUF.size()]])
	return _fresh(func() -> String: return "%d %s %s" % [_rng.randi_range(2, 98) * 10, TOWERS[_rng.randi() % TOWERS.size()], ["Street", "Avenue", "Square"][_rng.randi() % 3]])


func firm() -> String:
	var a: Variant = _next("firms", FIRMS)
	if a != null: used[a] = true; return a
	return _fresh(func() -> String: return "%s %s" % [OWNERS[_rng.randi() % OWNERS.size()].to_upper(), ["FREIGHT", "TRUST", "FILMS", "STEEL", "LABS", "TELEGRAPH", "OPTICAL", "SHIPPING", "TYPEWRITERS", "BISCUITS", "PUBLISHING", "ELEVATORS", "BALLOONS", "PLASTICS", "ZIPPERS", "MAPS"][_rng.randi() % 16]])


func hotel() -> String:
	var a: Variant = _next("hotels", HOTELS)
	if a != null: used[a] = true; return a
	return _fresh(func() -> String: return ("Hotel " if _rng.randf() < .5 else "The ") + [TOWERS[_rng.randi() % TOWERS.size()], _any(ADJ).get_slice(" ", 0), _any(FIRST)][_rng.randi() % 3])


## [name in lights, picture]
func neon() -> Array:
	var a: Variant = _next("neon", NEON)
	if a != null: used[a[0]] = true; return a
	var kind: Array = [["Club %s", "martini"], ["Cafe %s", "cup"], ["%s Lounge", "moon"], ["%s Room", "star"], ["%s Follies", "mask"], ["Bar %s", "wine"], ["%s Grill", "flame"], ["%s Theatre", "film"], ["%s Ballroom", "note"], ["%s Lanes", "pin"], ["%s Casino", "dice"]][_rng.randi() % 11]
	return [_fresh(func() -> String: return kind[0] % [TOWERS[_rng.randi() % TOWERS.size()], _any(ADJ), _any(FIRST)][_rng.randi() % 3]), kind[1]]


## [headline, small print, picture]
func ad() -> Array:
	var a: Variant = _next("ads", ADS)
	if a != null: used[a[0]] = true; return a
	var k: Array = ADW[_rng.randi() % ADW.size()]; var w := ""
	var t := _fresh(func() -> String: w = [_any(ADJ), TOWERS[_rng.randi() % TOWERS.size()]][_rng.randi() % 2]; return k[0] % w)
	return [t, k[1] % _any(ADJ).to_upper(), k[2]]


## [big words, small words] for a painted wall
func motto() -> PackedStringArray:
	var a: Variant = _next("motto", MOTTO)
	return (a as String).split("|") if a != null else PackedStringArray([shop()["name"], "SINCE %d" % _rng.randi_range(1889, 1961)])


## The one word of a name worth putting up in lights.
static func short(nm: String) -> String:
	if nm.length() < 9: return nm
	var best := ""
	for w: String in nm.split(" "):
		if not w in ["The", "Hotel", "Club", "Cafe", "Bar", "Lounge", "Room", "Theatre", "Grill", "House"] and w.length() > best.length() and w.length() < 12: best = w
	return best if best != "" else nm
