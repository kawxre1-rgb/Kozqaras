// Közqaras — Expo Go нұсқасы.
// Сервердегі веб-қосымшаны (/app/) толық экранда ашады: камера, дауыс, 8 режим, SOS — бәрі сол жерде.
// Сервер мекенжайы бір рет жазылады және телефонда сақталады.
import { useEffect, useRef, useState } from 'react';
import {
  ActivityIndicator, Image, KeyboardAvoidingView, Linking, Platform, Pressable,
  StyleSheet, Text, TextInput, View, BackHandler,
} from 'react-native';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { StatusBar } from 'expo-status-bar';
import { WebView } from 'react-native-webview';
import AsyncStorage from '@react-native-async-storage/async-storage';

const BLUE = '#0147DA';
const KEY = 'kozqaras.server';

function normalize(v) {
  v = (v || '').trim().replace(/\/+$/, '');
  if (!v) return v;
  if (!/^https?:\/\//.test(v)) {
    const ip = /^[0-9.]+(:\d+)?$/.test(v) || v.startsWith('localhost');
    v = (ip ? 'http://' : 'https://') + v;
    if (ip && !/:\d+$/.test(v)) v += ':8000';
  }
  return v.replace(/\/app$/, '');
}

async function health(base) {
  const ctrl = new AbortController();
  const t = setTimeout(() => ctrl.abort(), 8000);
  try {
    const r = await fetch(base + '/api/health', { signal: ctrl.signal });
    if (!r.ok) return 'HTTP ' + r.status;
    const j = await r.json();
    if (j.ai === false) return 'AI өшірулі: .env ішіндегі кілттерді тексеріңіз';
    return null;
  } catch (e) {
    return e.name === 'AbortError' ? 'жауап жоқ (8 сек)' : String(e.message || e);
  } finally {
    clearTimeout(t);
  }
}

function ServerScreen({ initial, onSave, error }) {
  const [value, setValue] = useState(initial || '');
  const [status, setStatus] = useState(error ? 'Байланыс жоқ ❌ ' + error : '');
  const [busy, setBusy] = useState(false);

  const check = async () => {
    const base = normalize(value);
    if (!base) return setStatus('Мекенжайды жазыңыз.');
    setBusy(true);
    setStatus('Тексеріп жатырмын…');
    const err = await health(base);
    setBusy(false);
    setStatus(err ? 'Байланыс жоқ ❌ ' + err : 'Байланыс бар ✅');
    return err;
  };

  const save = async () => {
    const base = normalize(value);
    if (!base) return setStatus('Мекенжайды жазыңыз.');
    await AsyncStorage.setItem(KEY, base);
    onSave(base);
  };

  return (
    <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
      <View style={s.form}>
        <Image source={require('./assets/icon.png')} style={s.logo} accessibilityLabel="Közqaras" />
        <Text style={s.title} accessibilityRole="header">Közqaras сервері</Text>
        <Text style={s.help}>
          Сервер мекенжайын жазыңыз:{'\n'}
          • cloudflared немесе Render: https://…  (камера толық жұмыс істейді){'\n'}
          • Компьютер, бір Wi-Fi: 192.168.x.x:8000
        </Text>
        <TextInput
          style={s.input}
          value={value}
          onChangeText={setValue}
          placeholder="https://….trycloudflare.com"
          placeholderTextColor="#8A97B5"
          autoCapitalize="none"
          autoCorrect={false}
          keyboardType="url"
          accessibilityLabel="Сервер мекенжайы"
          onSubmitEditing={save}
        />
        <View style={s.row}>
          <Pressable style={[s.btn, s.btnOutline]} onPress={check} accessibilityRole="button" disabled={busy}>
            {busy ? <ActivityIndicator color={BLUE} /> : <Text style={[s.btnText, { color: BLUE }]}>Тексеру</Text>}
          </Pressable>
          <Pressable style={s.btn} onPress={save} accessibilityRole="button">
            <Text style={s.btnText}>Сақтау</Text>
          </Pressable>
        </View>
        {!!status && <Text style={s.status} accessibilityLiveRegion="polite">{status}</Text>}
      </View>
    </KeyboardAvoidingView>
  );
}

function Main() {
  const [server, setServer] = useState(null); // null — жүктелуде, '' — жазылмаған
  const [editing, setEditing] = useState(false);
  const [error, setError] = useState('');
  const web = useRef(null);
  const canBack = useRef(false);

  useEffect(() => {
    AsyncStorage.getItem(KEY).then(async (v) => {
      v = v || '';
      setServer(v);
      if (!v) return setEditing(true);
      const err = await health(v);
      if (err) { setError(err); setEditing(true); }
    });
  }, []);

  useEffect(() => {
    if (Platform.OS !== 'android') return;
    const sub = BackHandler.addEventListener('hardwareBackPress', () => {
      if (!editing && canBack.current && web.current) { web.current.goBack(); return true; }
      return false;
    });
    return () => sub.remove();
  }, [editing]);

  if (server === null) {
    return <View style={s.center}><ActivityIndicator size="large" color={BLUE} /></View>;
  }

  if (editing || !server) {
    return (
      <ServerScreen
        initial={server}
        error={error}
        onSave={(v) => { setServer(v); setError(''); setEditing(false); }}
      />
    );
  }

  // Сыртқы сілтемелер (SMS, қоңырау, WhatsApp, карта) телефонның өз қосымшаларында ашылады
  const onNav = (req) => {
    const url = req.url || '';
    if (url.startsWith(server) || url.startsWith('about:') || url.startsWith('data:') || url.startsWith('blob:')) return true;
    if (req.isTopFrame === false) return true;
    Linking.openURL(url).catch(() => {});
    return false;
  };

  return (
    <View style={{ flex: 1 }}>
      <WebView
        ref={web}
        source={{ uri: server + '/app/' }}
        style={{ flex: 1 }}
        originWhitelist={['*']}
        onShouldStartLoadWithRequest={onNav}
        onNavigationStateChange={(n) => { canBack.current = n.canGoBack; }}
        javaScriptEnabled
        domStorageEnabled
        geolocationEnabled
        allowsInlineMediaPlayback
        mediaPlaybackRequiresUserAction={false}
        mediaCapturePermissionGrantType="grant"
        allowsBackForwardNavigationGestures
        mixedContentMode="always"
        setSupportMultipleWindows={false}
        startInLoadingState
        renderLoading={() => <View style={s.center}><ActivityIndicator size="large" color={BLUE} /></View>}
        onError={(e) => { setError(e.nativeEvent.description || 'жүктелмеді'); setEditing(true); }}
        onHttpError={(e) => { if (e.nativeEvent.statusCode >= 500) { setError('HTTP ' + e.nativeEvent.statusCode); setEditing(true); } }}
      />
      {/* Серверді ауыстыру: төменгі сол жақ бұрыштағы кішкентай батырма */}
      <Pressable
        style={s.gear}
        onPress={() => { setError(''); setEditing(true); }}
        accessibilityRole="button"
        accessibilityLabel="Сервер мекенжайын өзгерту"
        hitSlop={8}
      >
        <Text style={{ fontSize: 16 }}>🌐</Text>
      </Pressable>
    </View>
  );
}

export default function App() {
  return (
    <SafeAreaProvider>
      <SafeAreaView style={{ flex: 1, backgroundColor: '#fff' }} edges={['top', 'bottom']}>
        <StatusBar style="dark" />
        <Main />
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

const s = StyleSheet.create({
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: '#fff' },
  form: { flex: 1, justifyContent: 'center', padding: 24, backgroundColor: '#F5F8FF' },
  logo: { width: 96, height: 96, borderRadius: 22, alignSelf: 'center', marginBottom: 12 },
  title: { fontSize: 26, fontWeight: '800', color: '#03248B', textAlign: 'center', marginBottom: 12 },
  help: { fontSize: 16, lineHeight: 24, color: '#4A5B7A', marginBottom: 16 },
  input: {
    borderWidth: 2, borderColor: BLUE, borderRadius: 14, paddingHorizontal: 16, paddingVertical: 14,
    fontSize: 18, color: '#0B1B48', backgroundColor: '#fff',
  },
  row: { flexDirection: 'row', gap: 12, marginTop: 16 },
  btn: { flex: 1, backgroundColor: BLUE, borderRadius: 14, paddingVertical: 16, alignItems: 'center', justifyContent: 'center' },
  btnOutline: { backgroundColor: '#fff', borderWidth: 2, borderColor: BLUE },
  btnText: { color: '#fff', fontSize: 18, fontWeight: '800' },
  status: { marginTop: 16, fontSize: 17, color: '#0B1B48', textAlign: 'center' },
  gear: {
    position: 'absolute', left: 6, bottom: 6, width: 30, height: 30, borderRadius: 15,
    backgroundColor: 'rgba(255,255,255,0.85)', alignItems: 'center', justifyContent: 'center', opacity: 0.7,
  },
});
