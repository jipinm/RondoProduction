// Currency precision must match the API's amountToMinorUnits, which rejects extra decimals.
const ZERO_DECIMAL = ['JPY', 'KRW', 'VND', 'XAF', 'XOF', 'XPF'];
const THREE_DECIMAL = ['BHD', 'IQD', 'JOD', 'KWD', 'LYD', 'OMR', 'TND'];

export const roundToCurrency = (amount: number, currency: string): number => {
  const code = currency.toUpperCase();
  const factor = ZERO_DECIMAL.includes(code) ? 1 : THREE_DECIMAL.includes(code) ? 1000 : 100;
  return Math.round(amount * factor) / factor;
};
