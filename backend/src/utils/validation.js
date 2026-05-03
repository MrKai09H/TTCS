// Validation rules for recommendations
function validateRecommendations(recommendations) {
  const validated = [];

  for (const rec of recommendations) {
    if (!isValidRecommendation(rec)) {
      console.warn('Invalid recommendation:', rec);
      continue;
    }

    // Validate pump duration
    if (rec.type === 'pump' && rec.durationSec > 20) {
      rec.durationSec = 20; // Cap at 20 seconds
    }

    // Additional validations can be added here
    // e.g., check timing, prevent rapid toggling, etc.

    validated.push(rec);
  }

  return validated;
}

function isValidRecommendation(rec) {
  return (
    rec &&
    typeof rec.type === 'string' &&
    ['pump', 'fan', 'light'].includes(rec.type) &&
    typeof rec.action === 'string' &&
    ['on', 'off'].includes(rec.action) &&
    typeof rec.durationSec === 'number' &&
    rec.durationSec >= 0 &&
    typeof rec.reason === 'string'
  );
}

module.exports = {
  validateRecommendations
};