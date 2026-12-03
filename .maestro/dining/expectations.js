// Both UTC dates are inside the device's seven-day picker, even across time zones.
const today = new Date();
const baseline = today.toISOString().slice(0, 10);
today.setUTCDate(today.getUTCDate() - 1);
const alternate = today.toISOString().slice(0, 10);

function dateKey(date) {
    return date.slice(2).replace(/-/g, '');
}

function fetchDay(date) {
    const response = http.get('https://api.stage.koreatech.in/dinings?date=' + dateKey(date));
    if (!response.ok) throw new Error('Stage dining ' + date + ': HTTP ' + response.status);
    const rows = json(response.body);
    if (!Array.isArray(rows) || rows.some(row => row.date !== date)) {
        throw new Error('Unexpected dining response for ' + date);
    }
    return rows;
}

function result(rows, date, type, index) {
    const places = ['A코너', 'B코너', 'C코너', '능수관', '2캠퍼스'];
    const cards = rows.filter(row => row.type === type && places.includes(row.place) &&
        !(row.menu && row.menu[0] === '미운영'));
    const key = dateKey(date);
    const expected = { date: key, page: 'dining-menu-' + index + '-' + key, empty: cards.length === 0 };
    if (expected.empty) return expected;

    // Check an actual dish on the first operating card with menu text, not a tab or footer.
    cards.sort((a, b) => places.indexOf(a.place) - places.indexOf(b.place));
    for (const card of cards) {
        const offset = (card.menu || []).findIndex(name => name.trim().length > 0);
        if (offset < 0) continue;
        expected.dish = 'dining-dish-' + card.id + '-' + offset;
        expected.text = '^' + card.menu[offset].replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '$';
        return expected;
    }
    throw new Error('Operating cards have no menu text: ' + date + ' ' + type);
}

const baselineRows = fetchDay(baseline);
output.baselineDate = dateKey(baseline);
output.alternateDate = dateKey(alternate);
output.breakfast = result(baselineRows, baseline, 'BREAKFAST', 0);
output.dinner = result(baselineRows, baseline, 'DINNER', 2);
output.alternateDinner = result(fetchDay(alternate), alternate, 'DINNER', 2);
