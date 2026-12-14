import '../../../core/utils/ist_date.dart';

/// The ride room's daily question: one of 60, picked by the Ahmedabad day
/// of the year, so everyone sees the same one and it changes at midnight.
abstract final class Icebreakers {
  static String forDay(DateTime now) =>
      all[(IstDate.dayOfYear(now) - 1) % all.length];

  static const List<String> all = [
    // Chai
    'Cutting chai or full cup?',
    'Masala chai or adrak wali?',
    'Best chai stall near your station?',
    'Chai with khari or with biscuit?',
    'How many chais before 11 am, honestly?',
    'Tea or coffee person? No judging... okay, a little.',
    'Kadak, medium or extra sugar?',
    'Your perfect chai-time snack?',
    'Tapri chai or café latte?',
    'Chai in a kulhad or a glass?',
    // Food
    'Khaman or dhokla? Pick one, boss.',
    'Best fafda-jalebi in town?',
    'Manek Chowk: pav bhaji or sandwich?',
    'Thepla with chhundo or with achaar?',
    'Your go-to dabeli spot?',
    'Gujarati thali: dal sweet or not?',
    'Favourite late-night snack in Ahmedabad?',
    'Khichdi-kadhi or dal-bhaat?',
    'Undhiyu season: yay or nay?',
    'Best gola flavour in summer?',
    'Sev usal, misal or vada pav?',
    'Which farsan shop never disappoints?',
    'Ice-cream after dinner? Which one?',
    'Puri-shaak or poha for breakfast?',
    'Sweetest mithai you love?',
    // Ahmedabad
    'Sabarmati Riverfront: morning walk or evening?',
    'Kankaria: Kids City or the toy train?',
    'Favourite pol in the old city?',
    'Best spot to fly kites on Uttarayan?',
    'Navratri: Garba all night or two rounds and done?',
    'Law Garden shopping: what did you last buy?',
    'Favourite place for a Sunday outing?',
    'Which Ahmedabad landmark should every tourist see?',
    'SG Highway café or old-city chai?',
    'Best place to watch the sunset in the city?',
    'Your metro stop for the best street food?',
    'One thing you love about amdavadi people?',
    'Which part of town do you call home?',
    'Rainy day in Amdavad: plan kya hai?',
    'Best memory from a Navratri night?',
    'Weekend trip from Ahmedabad: where to?',
    'Morning person or night owl on the metro?',
    'Window seat or near the door?',
    'What do you do on the metro: music, reels or nap?',
    'Where are you headed today?',
    // Music
    'Song on repeat this week?',
    'Garba song that always gets you dancing?',
    'Bollywood old-school or new hits?',
    'Best song for a metro ride?',
    'Arijit or Shreya? Choose wisely.',
    'Gujarati folk or indie music?',
    'Last concert you went to?',
    'Headphones in or listening to the city?',
    'Which song reminds you of college days?',
    'Dandiya beats or DJ remix?',
    'One song everyone should know?',
    'Podcast or playlist on the way to work?',
    'Antakshari champ or audience?',
    'Favourite movie song this year?',
    'Which singer would you love to meet?',
  ];
}
