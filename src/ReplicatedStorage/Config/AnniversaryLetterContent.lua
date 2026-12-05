--!strict
--[[
    ASTERIA: THE WORLD I BUILT FOR YOU — THE PROMISE BEYOND THE STARS
    Editable 5-Page Personal Anniversary & Proposal Letter Configuration
    --------------------------------------------------------------------
    HOW TO PERSONALIZE:
    Open `ReplicatedStorage -> Config -> AnniversaryLetterContent` in Roblox Studio
    (or edit `src/ReplicatedStorage/Config/AnniversaryLetterContent.lua`) to customize
    names, personal memories, inside jokes, or notes at any time.

    NOTE: Preserves February 25, 2024 as the cherished anniversary date and never
    invents unverified personal real-life memories.
]]

local AnniversaryLetterContent = {
    AnniversaryDateISO = "2024-02-25",
    AnniversaryDisplayDate = "February 25, 2024",
    CipherCode = "02252024",
    CalendarMonthTitle = "FEBRUARY 2024",
    CalendarHighlightedDay = 25,

    RecipientDisplayName = "My Favorite Person", -- Editable recipient title/name
    SenderDisplayName = "With all my love, always", -- Editable signature

    EnvelopeTitle = "The Promise Beyond the Stars",
    EnvelopeSubtitle = "February 25, 2024 · Written in Starlight for You",
    EnvelopeSealText = "02 · 25 · 2024",
    SignatureLine = "Forever yours, in every sky.",

    -- Displayed at the conclusion of Page 5 before transitioning into the Proposal Cinematic
    PreProposalTransitionPrompt = "There's one more thing I want to ask you...",

    -- Editable 5-Section Personal Letter Structure
    Pages = {
        {
            PageNumber = 1,
            SectionTag = "PAGE I · A WORLD MADE FOR YOU",
            Header = "A World Made for You",
            Subheader = "Where Every Lantern & Blossom Began",
            Body = table.concat({
                "Every valley, lantern-lit street, quiet tide, and starlit sky across Asteria was built with a single wish at its heart: to create a place that feels as warm, gentle, and unforgettable as what you mean to me.",
                "",
                "From the first purple tulips beneath the Tree of First Meeting to this quiet garden beyond the stars, nothing here was placed by chance. Every path was drawn so you would know how deeply you are cherished.",
                "",
                "You didn't just step into a story—you are the reason this entire world exists.",
            }, "\n"),
            FooterNote = "I · Asteria — Built for You",
        },
        {
            PageNumber = 2,
            SectionTag = "PAGE II · EVERYTHING WE HAVE SHARED",
            Header = "Everything We Have Shared",
            Subheader = "Since February 25, 2024",
            Body = table.concat({
                "Looking back to February 25, 2024, it still amazes me how one date could quietly change the way every ordinary day feels.",
                "",
                "Thank you for every laugh, every late conversation, every quiet moment of comfort, and every memory we have built side by side since that day.",
                "",
                "[Owner Personalization Note: You can edit this paragraph in ReplicatedStorage.Config.AnniversaryLetterContent to include your own favorite real-life memories, places, songs, or moments together.]",
            }, "\n"),
            FooterNote = "II · February 25, 2024",
        },
        {
            PageNumber = 3,
            SectionTag = "PAGE III · THROUGH EVERY SEASON",
            Header = "Through Every Season",
            Subheader = "In Sunshine, Rain, & Quiet Starlight",
            Body = table.concat({
                "Real love isn't measured only when the skies are clear—it lives in patience, in listening, in holding onto each other's hand when days feel heavy, and in choosing each other again and again.",
                "",
                "Through gentle spring breezes, sudden rain, winter frost, and quiet nights, thank you for growing with me, forgiving gently, and building something steady and real together.",
                "",
                "Whatever season comes next, there is nowhere else I would rather be than walking right beside you.",
            }, "\n"),
            FooterNote = "III · Choosing Each Other Always",
        },
        {
            PageNumber = 4,
            SectionTag = "PAGE IV · MY FAVORITE PERSON",
            Header = "My Favorite Person",
            Subheader = "The Light at the Center of Every Sky",
            Body = table.concat({
                "Out of everywhere life could take me, my favorite place will always be wherever you are.",
                "",
                "You bring warmth into spaces I didn't even realize were cold, and you make the simplest moments feel worth remembering forever. Seeing you smile—and building something just to bring joy to your heart—is one of the greatest gifts of my life.",
                "",
                "Thank you for being my safe harbor, my best friend, and my favorite person.",
            }, "\n"),
            FooterNote = "IV · Heart of My Universe",
        },
        {
            PageNumber = 5,
            SectionTag = "PAGE V · THE PROMISE",
            Header = "The Promise Beyond the Stars",
            Subheader = "One Final Question Waiting Under the Blossoms",
            Body = table.concat({
                "\"If I could build a thousand worlds, I would still make every single one lead me back to you.\"",
                "",
                "We have crossed every bridge, lit every lantern, and followed the constellations all the way to the edge of the sky—yet the truest part of our story is only just beginning.",
                "",
                "Close this letter whenever your heart is ready, turn toward the blossoms, and take my hand...",
            }, "\n"),
            FooterNote = "V · There's One More Thing I Want to Ask You...",
            TriggersProposal = true,
        },
    },
}

return AnniversaryLetterContent
