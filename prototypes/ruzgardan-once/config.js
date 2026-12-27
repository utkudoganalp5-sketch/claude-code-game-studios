// PROTOTYPE - NOT FOR PRODUCTION
// Question: Silinen izler arasından seçip ne olduğunu çözmek, tek bölüm boyunca ilgi çekici mi?
// Date: 2026-12-27
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html); the tweak panel, an add-on, writes them back here.
window.CONFIG = {
  seed: 1, // every gameplay random call reads rng(), seeded from this (or ?seed= in the address)
  volume: { value: 0.6, min: 0, max: 1, step: 0.05 },
  // The wind: seconds after the first trace is read until each trace is gone, far to near.
  gone_5: { value: 26, min: 8, max: 120, step: 1 },
  gone_4: { value: 41, min: 8, max: 160, step: 1 },
  gone_3: { value: 56, min: 8, max: 200, step: 1 },
  gone_2: { value: 71, min: 8, max: 240, step: 1 },
  wind_pace: { value: 1, min: 0.3, max: 3, step: 0.05 }, // multiplies the wind's clock
  refill: { value: 5, min: 0, max: 30, step: 1 }, // sand patches a second blown back while you read, at full wind
  // Your hands and feet
  walk_speed: { value: 0.2, min: 0.05, max: 1, step: 0.01 }, // share of the valley walked in a second
  brush: { value: 46, min: 15, max: 120, step: 1 }, // the finger's groove: radius in patch units
  reveal_need: { value: 0.75, min: 0.3, max: 1, step: 0.05 }, // share of a trace's marks to uncover before you can read it
  ghost_time: { value: 3.4, min: 1, max: 8, step: 0.1 }, // seconds the memory plays after a reading
  caption_time: { value: 3.4, min: 1, max: 8, step: 0.1 }, // seconds each story line stays
};
