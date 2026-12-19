# Theme ও Background

## Theme বদলানো
Game-এ **SETTINGS** চেপে **BOARD AND LINE COLOURS** থেকে একটা Theme বেছে নিন।

| Theme | রূপ |
|---|---|
| Paper | সাদা Board, সরু গাঢ় নীল লাইন (আপনার ছবির মতো) |
| Night | গাঢ় Board, উজ্জ্বল রঙিন মোটা লাইন |
| Ocean | হালকা নীল Board, নীল-সবুজ লাইন |
| Forest | ক্রিম Board, সবুজ-বাদামি লাইন |
| Sunset | পীচ Board, লাল-কমলা লাইন |
| Graphite | কালো-ধূসর Board, সাদা লাইন |

পছন্দ নিজে থেকে Save হয়।

## নিজের Background ছবি
**SETTINGS → PICK IMAGE** চেপে Gallery থেকে ছবি বাছুন।
- ছবি ফোনের ভেতরেই থাকে (`user://custom_background.jpg`), কোথাও যায় না।
- **DIM** বোতামে ছবি কতটা অন্ধকার হবে (০/১৫/৩০/৪৫/৬০%) ঠিক করুন, যাতে লেখা পড়া যায়।
- **REMOVE** চাপলে ছবি সরে যায়।
- Android-এ প্রথমবার ছবির অনুমতি চাইবে। অনুমতি না দিলে ছবি খুলবে না।

## নতুন Theme যোগ করা (Developer)
`scripts/ui/theme_library.gd`-এ `_all()`-এ একটি Entry ও `ORDER`-এ নাম যোগ করুন। অন্য কিছু বদলাতে হবে না।
