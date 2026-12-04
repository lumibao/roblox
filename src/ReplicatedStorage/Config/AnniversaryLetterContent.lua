--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU
    Editable Personal Anniversary Letter Configuration
    --------------------------------------------------
    HOW TO EDIT:
    Open this ModuleScript in Roblox Studio (ReplicatedStorage -> Config -> AnniversaryLetterContent)
    and edit any page's Title, Subtitle, or Body paragraphs freely.
    The in-game Anniversary Letter UI in THE ROOM OF US automatically formats,
    paginates, and animates every entry in `Pages` below.

    NOTE: Only supplied personal details (February 25, 2024, Asteria, purple tulips,
    and the world built for you) are included here—no fabricated personal memories.
]]

local AnniversaryLetterContent = {
    AnniversaryDateISO = "2024-02-25",
    AnniversaryDisplayDate = "February 25, 2024",
    CipherCode = "02252024",
    CalendarMonthTitle = "FEBRUARY 2024",
    CalendarHighlightedDay = 25,

    EnvelopeTitle = "For You — In Every Sky of Asteria",
    EnvelopeSealText = "02 · 25 · 2024",
    SignatureLine = "With all my love, always.",

    -- Add, remove, or edit pages below at any time.
    Pages = {
        {
            PageNumber = 1,
            Header = "February 25, 2024",
            Subheader = "Where Our Constellation Began",
            Body = table.concat({
                "Welcome to The Room of Us.",
                "",
                "Every valley, lantern-lit street, starlit tide, and floating island across Asteria was built with one quiet wish in mind: to give you a world that feels as radiant, gentle, and unforgettable as what February 25, 2024 means to me.",
                "",
                "Look up at the ceiling above this desk—every star up there is steady, patient, and bright. Even when night falls across the eight regions outside these windows, this sanctuary keeps shining for you.",
            }, "\n"),
            FooterNote = "Page I · The Date Written in Starlight",
        },
        {
            PageNumber = 2,
            Header = "A Garden of Purple Tulips",
            Subheader = "From the Tree of First Meeting to Beyond the Stars",
            Body = table.concat({
                "All throughout the Forgotten Garden and right beside these windows, purple tulips bloom without fading.",
                "",
                "Hatsuki was placed beneath the Tree of First Meeting so you would never walk a single trail of this world alone—whether crossing the lantern bridges of Lunaria, listening to the chimes of Moonveil Forest, or watching the sunset over Starfall Coast.",
                "",
                "Every puzzle solved and every constellation awakened along the way leads back to one simple truth: you are the heart of this story.",
            }, "\n"),
            FooterNote = "Page II · Every Path Leads to You",
        },
        {
            PageNumber = 3,
            Header = "Our Personal Space",
            Subheader = "(Editable Keepsake Page — Customize Freely in Studio)",
            Body = table.concat({
                "Since February 25, 2024, every day has carried a new light.",
                "",
                "[Author Note: You can edit this page directly inside ReplicatedStorage.Config.AnniversaryLetterContent to add your own private words, inside jokes, favorite songs, or personal wishes whenever you are ready.]",
                "",
                "No matter how far you wander across Asteria after the credits roll, this room, these purple tulips, and this desk will always remain unlocked and waiting for you.",
            }, "\n"),
            FooterNote = "Page III · Forever & Beyond",
        },
        {
            PageNumber = 4,
            Header = "The World I Built for You",
            Subheader = "Happy Anniversary · February 25, 2024",
            Body = table.concat({
                "Thank you for stepping into Asteria, for naming its hero, for following the starlight to the very top of the sky, and for opening this letter.",
                "",
                "Check the hidden latch beneath the writing desk if you haven't yet—there is one more small keepsake resting inside, sealed with our date.",
                "",
                "Here is to February 25, 2024, and to every chapter still ahead of us.",
            }, "\n"),
            FooterNote = "Page IV · Always Yours",
        },
    },
}

return AnniversaryLetterContent
