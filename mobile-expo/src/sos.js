// SOS: орынды анықтап, туысқа SMS / WhatsApp жібереді немесе қоңырау шалады
import * as Location from 'expo-location';
import * as SMS from 'expo-sms';
import { Linking } from 'react-native';

export async function getPlace() {
  try {
    const { granted } = await Location.requestForegroundPermissionsAsync();
    if (!granted) return null;
    const p = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.Balanced });
    return { lat: p.coords.latitude.toFixed(5), lng: p.coords.longitude.toFixed(5) };
  } catch { return null; }
}

export function sosText(place, lastSeen, lang) {
  const map = place ? `https://maps.google.com/?q=${place.lat},${place.lng}` : '';
  const T = {
    kk: ['🆘 Маған көмек керек!', 'Мен осы жердемін:', 'Жанар соңғы көргені:'],
    ru: ['🆘 Мне нужна помощь!', 'Я здесь:', 'Последнее, что видел Жанар:'],
    en: ['🆘 I need help!', 'I am here:', 'What Zhanar last saw:'],
  }[lang];
  return [T[0], map && `${T[1]} ${map}`, lastSeen && `${T[2]} ${lastSeen}`].filter(Boolean).join('\n');
}

const digits = p => (p || '').replace(/[^\d+]/g, '');

export async function sendSms(phone, text) {
  if (await SMS.isAvailableAsync()) { await SMS.sendSMSAsync([digits(phone)], text); return; }
  await Linking.openURL(`sms:${digits(phone)}?body=${encodeURIComponent(text)}`);
}

export function sendWhatsApp(phone, text) {
  return Linking.openURL(`https://wa.me/${digits(phone).replace('+', '')}?text=${encodeURIComponent(text)}`);
}

export function call(phone) {
  return Linking.openURL(`tel:${digits(phone)}`);
}
