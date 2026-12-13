// Port of astrology/tajika/sahams.py: the Tajika saham formulas,
// (A - B) + C by day and by night.

/// Saham name -> {'Day': [A, B, C], 'Night': [A, B, C]}.
const Map<String, Map<String, List<String>>> sahams = {
  'Punya': {
    'Day': ['Moon', 'Sun', 'Ascendant'],
    'Night': ['Sun', 'Moon', 'Ascendant'],
  }, // Fortune
  'Vidya': {
    'Day': ['Sun', 'Moon', 'Ascendant'],
    'Night': ['Sun', 'Moon', 'Ascendant'],
  }, // Knowledge/Education
  'Yasha': {
    'Day': ['Jupiter', 'Punya', 'Ascendant'],
    'Night': ['Punya', 'Jupiter', 'Ascendant'],
  }, // Fame
  'Vitta': {
    'Day': ['Jupiter', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Jupiter', 'Ascendant'],
  }, // Wealth (Dhana)
  'Rajya': {
    'Day': ['Saturn', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Saturn', 'Ascendant'],
  }, // Kingdom/Power
  'Mahatmya': {
    'Day': ['Punya', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Punya', 'Ascendant'],
  }, // Greatness
  'Asha': {
    'Day': ['Saturn', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Saturn', 'Ascendant'],
  }, // Hope/Desire
  'Samarthya': {
    'Day': ['Mars', 'Asc_Lord', 'Ascendant'],
    'Night': ['Asc_Lord', 'Mars', 'Ascendant'],
  }, // Ability
  'Bhratri': {
    'Day': ['Jupiter', 'Saturn', 'Ascendant'],
    'Night': ['Saturn', 'Jupiter', 'Ascendant'],
  }, // Borther
  'Matri': {
    'Day': ['Moon', 'Venus', 'Ascendant'],
    'Night': ['Venus', 'Moon', 'Ascendant'],
  }, // Mother
  'Pitri': {
    'Day': ['Sun', 'Saturn', 'Ascendant'],
    'Night': ['Saturn', 'Sun', 'Ascendant'],
  }, // Father
  'Putra': {
    'Day': ['Jupiter', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Jupiter', 'Ascendant'],
  }, // Children
  'Jivita': {
    'Day': ['Saturn', 'Jupiter', 'Ascendant'],
    'Night': ['Jupiter', 'Saturn', 'Ascendant'],
  }, // Life
  'Roga': {
    'Day': ['Ascendant', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Ascendant', 'Ascendant'],
  }, // Disease
  'Shatru': {
    'Day': ['Mars', 'Saturn', 'Ascendant'],
    'Night': ['Saturn', 'Mars', 'Ascendant'],
  }, // Enemy
  'Vivaha': {
    'Day': ['Venus', 'Saturn', 'Ascendant'],
    'Night': ['Saturn', 'Venus', 'Ascendant'],
  }, // Marriage
  'Mrityu': {
    'Day': ['Mars', 'Saturn', 'Cusp8'],
    'Night': ['Saturn', 'Mars', 'Cusp8'],
  }, // Death
  'Bandhana': {
    'Day': ['Mercury', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Mercury', 'Ascendant'],
  }, // Imprisonment
  'Deshantara': {
    'Day': ['Moon', 'Mercury', 'Ascendant'],
    'Night': ['Mercury', 'Moon', 'Ascendant'],
  }, // Foreign Travel
  'Vanik': {
    'Day': ['Moon', 'Mercury', 'Ascendant'],
    'Night': ['Mercury', 'Moon', 'Ascendant'],
  }, // Commerce (Same as Deshantara often)
  'Karya Siddhi': {
    'Day': ['Saturn', 'Sun', 'Ascendant'],
    'Night': ['Sun', 'Saturn', 'Ascendant'],
  }, // Success
  'Santap': {
    'Day': ['Saturn', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Saturn', 'Ascendant'],
  }, // Sorrow
  'Shraddha': {
    'Day': ['Venus', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Venus', 'Ascendant'],
  }, // Devotion/Love
  'Preeti': {
    'Day': ['Venus', 'Moon', 'Ascendant'],
    'Night': ['Venus', 'Moon', 'Ascendant'],
  }, // Affection
  'Jadya': {
    'Day': ['Mars', 'Saturn', 'Ascendant'],
    'Night': ['Saturn', 'Mars', 'Ascendant'],
  }, // Lethargy
  'Vyapara': {
    'Day': ['Mars', 'Mercury', 'Ascendant'],
    'Night': ['Mercury', 'Mars', 'Ascendant'],
  }, // Business
  'Paradesha': {
    'Day': ['Cusp9', 'Cusp9_Lord', 'Ascendant'],
    'Night': ['Cusp9', 'Cusp9_Lord', 'Ascendant'],
  }, // Foreign Land
  'Artha': {
    'Day': ['Cusp2', 'Cusp2_Lord', 'Ascendant'],
    'Night': ['Cusp2', 'Cusp2_Lord', 'Ascendant'],
  }, // Finance
  'Labha': {
    'Day': ['Cusp11', 'Cusp11_Lord', 'Ascendant'],
    'Night': ['Cusp11', 'Cusp11_Lord', 'Ascendant'],
  }, // Gain
  'Karma': {
    'Day': ['Mars', 'Mercury', 'Ascendant'],
    'Night': ['Mercury', 'Mars', 'Ascendant'],
  }, // Action/Work
  'Kali': {
    'Day': ['Jupiter', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Jupiter', 'Ascendant'],
  }, // Strife
  'Kshama': {
    'Day': ['Jupiter', 'Mars', 'Ascendant'],
    'Night': ['Mars', 'Jupiter', 'Ascendant'],
  }, // Forgiveness
  'Bandhu': {
    'Day': ['Mercury', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Mercury', 'Ascendant'],
  }, // Relatives
  'Jalapat': {
    'Day': ['Cancer', 'Cusp4', 'Ascendant'],
    'Night': ['Cancer', 'Cusp4', 'Ascendant'],
  }, // Water Journey (Approx)
  'Gaurava': {
    'Day': ['Jupiter', 'Moon', 'Ascendant'],
    'Night': ['Moon', 'Jupiter', 'Ascendant'],
  }, // Honor
  'Paran': {
    'Day': ['Moon', 'Sun', 'Ascendant'],
    'Night': ['Sun', 'Moon', 'Ascendant'],
  }, // Life Force (Check overlap with Punya)
};
