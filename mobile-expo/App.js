// SeeForMe AI — iPhone және Android (Expo). AI, қазақша дауыс және барлық режимдер — SeeForMe серверінде (backend/).
import { createContext, useContext, useEffect, useMemo, useRef, useState } from 'react';
import {
  View, Text, Pressable, ScrollView, TextInput, Modal, StyleSheet,
  Platform, KeyboardAvoidingView, ActivityIndicator, Linking,
} from 'react-native';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { CameraView, useCameraPermissions } from 'expo-camera';
import { ImageManipulator, SaveFormat } from 'expo-image-manipulator';
import { useAudioRecorder, RecordingPresets, requestRecordingPermissionsAsync, setAudioModeAsync } from 'expo-audio';
import { useFonts } from 'expo-font';
import { NotoSans_400Regular, NotoSans_700Bold } from '@expo-google-fonts/noto-sans';
import { PTSans_400Regular, PTSans_700Bold } from '@expo-google-fonts/pt-sans';
import { NotoSerif_400Regular, NotoSerif_700Bold } from '@expo-google-fonts/noto-serif';
import * as Haptics from 'expo-haptics';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { analyze, askAbout, voiceCommand, health, setServer } from './src/api';
import { say, sayResult, stop } from './src/voice';
import { play, radar } from './src/sounds';
import { getPlace, sosText, sendSms, sendWhatsApp, call } from './src/sos';
import { T, MODES, modeByKey, FONTS, THEMES, RED, GREEN } from './src/texts';
import { SERVER_URL, LIVE_INTERVAL_MS } from './config';

// Тема, қаріп өлшемі және шрифт барлық мәтінге осы контекст арқылы тарайды
const Ui = createContext({ th: THEMES.normal, scale: 1, font: FONTS[0] });

function Txt({ style, ...p }) {
  const { th, scale, font } = useContext(Ui);
  const f = StyleSheet.flatten([{ color: th.ink, fontSize: 16 }, style]) || {};
  const bold = ['700', '800', '900', 'bold'].includes(String(f.fontWeight));
  const out = { ...f, fontSize: f.fontSize * scale };
  if (f.lineHeight) out.lineHeight = f.lineHeight * scale;
  if (font.regular) { out.fontFamily = bold ? font.bold : font.regular; delete out.fontWeight; }
  return <Text {...p} style={out} />;
}

function Input({ style, ...p }) {
  const { th, scale, font } = useContext(Ui);
  return (
    <TextInput placeholderTextColor={th.sub} {...p}
      style={[{ minHeight: 56, borderWidth: 3, borderColor: th.line, borderRadius: 14, color: th.ink, backgroundColor: th.input, paddingHorizontal: 14 },
        style, { fontSize: 18 * scale, fontFamily: font.regular }]} />
  );
}

export default function Root() {
  const [loaded, error] = useFonts({ NotoSans_400Regular, NotoSans_700Bold, PTSans_400Regular, PTSans_700Bold, NotoSerif_400Regular, NotoSerif_700Bold });
  if (!loaded && !error) return <View style={{ flex: 1, backgroundColor: '#0B0B0B' }} />;
  return <SafeAreaProvider><App /></SafeAreaProvider>;
}

function App() {
  const [perm, requestPerm] = useCameraPermissions();
  const cam = useRef(null);
  const recorder = useAudioRecorder(RecordingPresets.HIGH_QUALITY);
  // --- баптаулар ---
  const [lang, setLang] = useState('kk');
  const [scale, setScale] = useState(1);
  const [fontKey, setFontKey] = useState('system');
  const [contrast, setContrast] = useState(true);
  const [rate, setRate] = useState(1);
  const [aiVoice, setAiVoice] = useState(true);
  const [allergens, setAllergens] = useState('');
  const [contact, setContact] = useState('');
  const [server, setServerUrl] = useState(SERVER_URL);
  const [online, setOnline] = useState(null);
  // --- күй ---
  const [mode, setModeState] = useState(MODES[1]);
  const [busy, setBusy] = useState(false);
  const [live, setLive] = useState(false);
  const [rec, setRec] = useState(false);
  const [res, setRes] = useState(null);
  const [hist, setHist] = useState([]);
  const [target, setTargetState] = useState('');
  const [question, setQuestion] = useState('');
  const [settings, setSettings] = useState(false);
  const [sos, setSos] = useState(null);
  const [lastUri, setLastUri] = useState(null);
  const busyRef = useRef(false);
  const modeRef = useRef(MODES[1]);
  const targetRef = useRef('');
  const lastTap = useRef(0);
  const holding = useRef(false);

  const t = T[lang];
  const th = contrast ? THEMES.contrast : THEMES.normal;
  const font = FONTS.find(f => f.key === fontKey) || FONTS[0];
  const ui = useMemo(() => ({ th, scale, font }), [th, scale, font]);
  const s = useMemo(() => makeStyles(th), [th]);
  const cfg = { lang, rate, aiVoice, allergens };

  const setMode = m => { modeRef.current = m; setModeState(m); };
  const setTarget = v => { targetRef.current = v; setTargetState(v); };

  // баптауларды жүктеу / сақтау
  useEffect(() => {
    AsyncStorage.getItem('seeforme').then(x => {
      if (!x) return;
      const v = JSON.parse(x);
      v.lang && setLang(v.lang); v.scale && setScale(v.scale); v.fontKey && setFontKey(v.fontKey);
      v.contrast !== undefined && setContrast(v.contrast); v.rate && setRate(v.rate);
      v.aiVoice !== undefined && setAiVoice(v.aiVoice); v.allergens && setAllergens(v.allergens);
      v.contact && setContact(v.contact); v.server && setServerUrl(v.server);
    }).catch(() => {});
  }, []);
  useEffect(() => {
    AsyncStorage.setItem('seeforme', JSON.stringify({ lang, scale, fontKey, contrast, rate, aiVoice, allergens, contact, server })).catch(() => {});
  }, [lang, scale, fontKey, contrast, rate, aiVoice, allergens, contact, server]);
  useEffect(() => { setServer(server); checkServer(); }, [server]);

  async function checkServer() {
    const h = await health();
    setOnline(!!(h && h.success));
    return h;
  }

  const speak = text => say(text, cfg);

  async function show(r, label) {
    setRes(r);
    setHist(h => [{ label: label || t.m[modeRef.current.key], text: r.result }, ...h].slice(0, 5));
    const warn = !!r.warning;
    if (!r.success || warn) Haptics.notificationAsync(Haptics.NotificationFeedbackType.Warning);
    else if (r.found === true && r.direction === 'center') Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
    else Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Medium);
    if (r.found === true || r.found === false) await radar(r.found, r.direction);
    else await play(r.success && !warn ? 'ok' : 'warn');
    sayResult(r, cfg);
  }

  function fail(e) {
    const msg = !server ? t.noServer : e?.kind === 'server' ? `${t.errServer} ${e.message || ''}` : t.errNet;
    setOnline(e?.kind === 'server');
    setRes({ success: false, result: msg, error: true });
    Haptics.notificationAsync(Haptics.NotificationFeedbackType.Error);
    play('warn').then(() => speak(msg));
  }

  async function sendPhoto(uri, isLive) {
    const m = modeRef.current;
    const r = await analyze(m, uri, cfg, { target: targetRef.current, live: isLive });
    setLastUri(uri);
    setOnline(true);
    await show(r);
  }

  async function capture(isLive = false) {
    if (busyRef.current || !cam.current) return;
    if (modeRef.current.key === 'find_object' && !targetRef.current.trim()) {
      if (!isLive) { setRes({ success: false, result: t.noTarget }); speak(t.noTarget); }
      return;
    }
    busyRef.current = true; setBusy(true);
    if (!isLive) { stop(); play('shot'); Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light); }
    try {
      const pic = await cam.current.takePictureAsync({ quality: 0.6, shutterSound: false });
      const img = await ImageManipulator.manipulate(pic.uri).resize({ width: 1024 }).renderAsync();
      const saved = await img.saveAsync({ compress: 0.7, format: SaveFormat.JPEG });
      busyRef.current = true;
      await sendPhoto(saved.uri, isLive);
    } catch (e) { fail(e); setLive(false); }
    finally { busyRef.current = false; setBusy(false); }
  }

  async function ask(q) {
    q = (q || '').trim();
    if (!q || busyRef.current) return;
    if (!lastUri) return capture(false);
    setQuestion(''); busyRef.current = true; setBusy(true); stop();
    try { await show(await askAbout(lastUri, q, cfg), '❓ ' + q); }
    catch (e) { fail(e); }
    finally { busyRef.current = false; setBusy(false); }
  }

  // Үздіксіз режим
  useEffect(() => {
    if (!live) return;
    let on = true;
    (async function loop() {
      while (on) {
        await capture(true);
        await new Promise(r => setTimeout(r, LIVE_INTERVAL_MS));
      }
    })();
    return () => { on = false; };
  }, [live, mode, lang, target]);

  function pickMode(m, silent) {
    setMode(m);
    if (!m.live) setLive(false);
    Haptics.selectionAsync();
    if (!silent) speak(T[lang].m[m.key]);
  }

  // ----- Дауыспен басқару: басып тұрып сөйлеу -----
  async function startRec() {
    if (rec || busyRef.current) return;
    const p = await requestRecordingPermissionsAsync();
    if (!p.granted) { speak(t.micPerm); return; }
    stop(); setLive(false);
    try {
      await play('rec');
      await setAudioModeAsync({ allowsRecording: true, playsInSilentMode: true });
      await recorder.prepareToRecordAsync();
      recorder.record();
      if (!holding.current) { await recorder.stop(); await setAudioModeAsync({ allowsRecording: false, playsInSilentMode: true }); return; }
      setRec(true);
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Heavy);
    } catch { setRec(false); }
  }

  async function stopRec() {
    if (!rec) return;
    setRec(false);
    try {
      await recorder.stop();
      await setAudioModeAsync({ allowsRecording: false, playsInSilentMode: true });
      if (!recorder.uri) return;
      busyRef.current = true; setBusy(true);
      const c = await voiceCommand(recorder.uri, !!lastUri);
      busyRef.current = false; setBusy(false);
      await runCommand(c);
    } catch (e) { busyRef.current = false; setBusy(false); fail(e); }
  }

  async function runCommand(c) {
    const a = c?.action;
    if (a === 'mode' && c.mode) {
      const m = modeByKey(c.mode);
      pickMode(m, true);
      if (c.target) setTarget(String(c.target));
      await play('ok'); speak(T[lang].m[m.key] + (c.target ? ': ' + c.target : ''));
    } else if (a === 'shoot') capture(false);
    else if (a === 'ask' && c.question) ask(String(c.question));
    else if (a === 'repeat') res && sayResult(res, cfg);
    else if (a === 'stop') { setLive(false); stop(); }
    else if (a === 'live') { if (!modeRef.current.live) pickMode(modeByKey('walk'), true); setLive(true); }
    else if (a === 'sos') openSos();
    else if (a === 'settings') setSettings(true);
    else if (a === 'bigger_text') { setScale(x => Math.min(2, +(x + 0.25).toFixed(2))); play('ok'); }
    else if (a === 'smaller_text') { setScale(x => Math.max(0.9, +(x - 0.25).toFixed(2))); play('ok'); }
    else if (a === 'language' && T[c.language]) { setLang(c.language); play('ok'); }
    else { await play('warn'); speak(t.notUnderstood); }
  }

  // ----- SOS -----
  async function openSos() {
    stop(); setLive(false);
    Haptics.notificationAsync(Haptics.NotificationFeedbackType.Warning);
    if (!contact.trim()) { setSettings(true); speak(t.noContact); return; }
    setSos('loading'); speak(t.sosPrep);
    const place = await getPlace();
    if (!place) speak(t.sosNoLoc);
    setSos({ text: sosText(place, res && res.success ? res.result : '', lang) });
  }

  function onCameraTap() {
    const now = Date.now();
    if (now - lastTap.current < 400) { lastTap.current = 0; capture(false); }
    else lastTap.current = now;
  }

  // ----- Камераға рұқсат -----
  if (!perm) return <View style={{ flex: 1, backgroundColor: th.bg }} />;
  if (!perm.granted) {
    return (
      <Ui.Provider value={ui}>
        <SafeAreaView style={[s.root, { alignItems: 'center', justifyContent: 'center', padding: 24 }]}>
          <Txt style={{ fontSize: 40, fontWeight: '800', color: th.accent, marginBottom: 16 }}>👁 SeeForMe</Txt>
          <Txt style={{ fontSize: 22, textAlign: 'center', marginBottom: 24 }}>{t.perm}</Txt>
          <Pressable style={s.shoot} onPress={() => (perm.canAskAgain ? requestPerm() : Linking.openSettings())} accessibilityRole="button">
            <Txt style={s.shootText}>{t.permBtn}</Txt>
          </Pressable>
        </SafeAreaView>
      </Ui.Provider>
    );
  }

  const arrow = res?.found ? { left: '⬅️', right: '➡️', center: '🎯' }[res.direction] : null;
  const tileW = 108 * Math.min(scale, 1.6);

  return (
    <Ui.Provider value={ui}>
      <SafeAreaView style={s.root}>
        <StatusBar style={contrast ? 'dark' : 'light'} />
        {/* Тақырып */}
        <View style={s.header}>
          <View style={{ flex: 1 }}>
            <Txt style={{ fontSize: 26, fontWeight: '800', color: th.onHead }} accessibilityRole="header">👁 SeeForMe AI</Txt>
            <Txt style={{ fontSize: 13, fontWeight: '700', color: th.onHead }}>
              {online === false ? '🔴 ' : online ? '🟢 ' : ''}{t.tag}
            </Txt>
          </View>
          <Pressable style={s.sosBtn} onPress={openSos} accessibilityRole="button" accessibilityLabel={t.sosT}>
            <Txt style={{ color: '#fff', fontSize: 18, fontWeight: '900' }}>SOS</Txt>
          </Pressable>
          <Pressable style={[s.setBtn, { borderColor: th.onHead }]} onPress={() => setSettings(true)} accessibilityRole="button" accessibilityLabel={t.set}>
            <Txt style={{ fontSize: 24 }}>⚙️</Txt>
          </Pressable>
        </View>

        <KeyboardAvoidingView style={{ flex: 1 }} behavior={Platform.OS === 'ios' ? 'padding' : undefined}>
          <ScrollView contentContainerStyle={{ paddingBottom: 40 }} keyboardShouldPersistTaps="handled">
            {/* Камера: екі рет түрту — сурет */}
            <Pressable style={s.camWrap} onPress={onCameraTap} accessibilityRole="button" accessibilityLabel={t.dbl}>
              <CameraView ref={cam} style={StyleSheet.absoluteFill} facing="back" />
              {busy && <View style={s.overlay}><ActivityIndicator size="large" color="#FFD400" /><Txt style={s.overlayText}>{t.busy}</Txt></View>}
              {rec && <View style={[s.overlay, { backgroundColor: 'rgba(229,36,59,.6)' }]}><Txt style={s.overlayText}>🎙 {t.listening}</Txt></View>}
              {arrow && !busy && !rec && <Text style={[s.arrow, res.direction === 'left' && { left: 20 }, res.direction === 'right' && { right: 20 }]}>{arrow}</Text>}
              {live && <View style={s.liveDot}><Txt style={{ color: '#fff', fontWeight: '800', fontSize: 14 }}>● LIVE</Txt></View>}
              {!busy && !rec && <View style={s.hint}><Txt style={{ color: '#fff', fontSize: 12, fontWeight: '700' }}>{t.dbl}</Txt></View>}
            </Pressable>

            {/* Режимдер */}
            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={{ paddingHorizontal: 14, gap: 10 }}>
              {MODES.map(m => (
                <Pressable key={m.key} onPress={() => pickMode(m)} style={[s.mode, { width: tileW }, mode.key === m.key && { backgroundColor: th.accent }]}
                  accessibilityRole="button" accessibilityState={{ selected: mode.key === m.key }} accessibilityLabel={t.m[m.key]}>
                  <Text style={{ fontSize: 28 }}>{m.icon}</Text>
                  <Txt style={{ fontWeight: '800', fontSize: 13, textAlign: 'center', marginTop: 4, color: mode.key === m.key ? th.onAccent : th.ink }}>{t.m[m.key]}</Txt>
                </Pressable>
              ))}
            </ScrollView>

            {mode.key === 'find_object' && (
              <View style={s.pad}>
                <Txt style={s.label}>{t.tq}</Txt>
                <Input value={target} onChangeText={setTarget} placeholder={t.tqp} accessibilityLabel={t.tq} />
              </View>
            )}

            {/* Негізгі батырмалар */}
            <View style={[s.pad, s.row]}>
              <Pressable style={[s.shoot, { flex: 2 }, busy && { opacity: 0.6 }]} onPress={() => capture(false)} disabled={busy} accessibilityRole="button" accessibilityLabel={t.shoot}>
                <Txt style={s.shootText}>📷 {busy ? t.busy : t.shoot}</Txt>
              </Pressable>
              {mode.live && (
                <Pressable style={[s.btn2, live && { backgroundColor: RED, borderColor: RED }]} onPress={() => setLive(v => !v)} accessibilityRole="button">
                  <Txt style={[s.btn2Text, live && { color: '#fff' }]}>{live ? '⏹ ' + t.liveOn : '🔁 ' + t.live}</Txt>
                </Pressable>
              )}
            </View>

            {/* Дауыспен басқару */}
            <View style={s.pad}>
              <Pressable style={[s.mic, rec && { backgroundColor: RED, borderColor: RED }]}
                onPressIn={() => { holding.current = true; startRec(); }}
                onPressOut={() => { holding.current = false; stopRec(); }}
                accessibilityRole="button" accessibilityLabel={t.hold} accessibilityHint={t.cmdHelp}>
                <Txt style={[s.btn2Text, { fontSize: 18 }, rec && { color: '#fff' }]}>🎙 {rec ? t.listening : t.hold}</Txt>
              </Pressable>
              <Txt style={{ color: th.sub, fontSize: 13, textAlign: 'center', marginTop: 6 }}>{t.cmdHelp}</Txt>
            </View>

            {/* Нәтиже */}
            <View style={[s.card, res?.warning ? { borderColor: RED } : null]}>
              {!!res?.warning && <View style={s.alert}><Txt style={{ color: '#fff', fontWeight: '800', fontSize: 17 }}>⚠️ {res.warning}</Txt></View>}
              <Txt style={{ fontSize: 23, fontWeight: '700', lineHeight: 31 }} accessibilityLiveRegion="polite">{res ? res.result : t.start}</Txt>
              {res && typeof res.confidence === 'number' && (
                <View style={{ marginTop: 8 }}>
                  <Txt style={{ color: th.sub, fontSize: 14, fontWeight: '700' }}>{t.conf}: {res.confidence}%</Txt>
                  <View style={[s.bar, { backgroundColor: th.bar }]}><View style={{ height: '100%', width: `${res.confidence}%`, backgroundColor: res.confidence < 60 ? RED : GREEN }} /></View>
                </View>
              )}
              <Pressable style={[s.btn2, { marginTop: 14, flex: 0 }]} onPress={() => res && sayResult(res, cfg)} accessibilityRole="button">
                <Txt style={s.btn2Text}>🔊 {t.again}</Txt>
              </Pressable>

              {/* Суретке сұрақ */}
              {lastUri && !res?.error && (
                <View style={{ marginTop: 18 }}>
                  <Txt style={s.label}>{t.aq}</Txt>
                  <View style={s.row}>
                    <Input style={{ flex: 1 }} value={question} onChangeText={setQuestion} onSubmitEditing={() => ask(question)} returnKeyType="send" accessibilityLabel={t.aq} />
                    <Pressable style={s.sendBtn} onPress={() => ask(question)} accessibilityRole="button" accessibilityLabel={t.send}>
                      <Txt style={{ fontSize: 26, fontWeight: '800', color: th.onAccent }}>→</Txt>
                    </Pressable>
                  </View>
                  <View style={s.chips}>
                    {t.chips.map(c => (
                      <Pressable key={c} style={s.chip} onPress={() => ask(c)} accessibilityRole="button">
                        <Txt style={{ fontWeight: '700', fontSize: 14 }}>{c}</Txt>
                      </Pressable>
                    ))}
                  </View>
                </View>
              )}

              {hist.length > 0 && (
                <View style={{ marginTop: 20 }}>
                  <Txt style={s.label}>{t.hist}</Txt>
                  {hist.map((h, i) => (
                    <View key={i} style={s.hist}><Txt style={{ color: th.sub, fontSize: 12, fontWeight: '700' }}>{h.label}</Txt><Txt style={{ fontSize: 15 }}>{h.text}</Txt></View>
                  ))}
                </View>
              )}
            </View>
          </ScrollView>
        </KeyboardAvoidingView>

        {/* SOS */}
        <Modal visible={!!sos} transparent animationType="fade" onRequestClose={() => setSos(null)}>
          <View style={s.sosBack}>
            <View style={s.sosCard}>
              <Txt style={{ fontSize: 26, fontWeight: '800', color: '#fff' }}>🆘 {t.sosT}</Txt>
              {sos === 'loading'
                ? <View style={{ padding: 30 }}><ActivityIndicator size="large" color="#FFD400" /><Txt style={{ color: '#ccc', textAlign: 'center', marginTop: 10 }}>{t.sosPrep}</Txt></View>
                : <>
                  <Txt style={s.sosMsg}>{sos?.text}</Txt>
                  <Txt style={{ color: '#ccc', fontSize: 15 }}>→ {contact}</Txt>
                  <Pressable style={[s.shoot, { marginTop: 18, backgroundColor: RED }]} onPress={() => { sendSms(contact, sos.text); setSos(null); }} accessibilityRole="button">
                    <Txt style={[s.shootText, { color: '#fff' }]}>{t.sms}</Txt>
                  </Pressable>
                  <View style={[s.row, { marginTop: 10 }]}>
                    <Pressable style={s.sosBtn2} onPress={() => { sendWhatsApp(contact, sos.text); setSos(null); }} accessibilityRole="button"><Txt style={{ color: '#fff', fontWeight: '800' }}>{t.wa}</Txt></Pressable>
                    <Pressable style={s.sosBtn2} onPress={() => { call(contact); setSos(null); }} accessibilityRole="button"><Txt style={{ color: '#fff', fontWeight: '800' }}>{t.callB}</Txt></Pressable>
                  </View>
                </>}
              <Pressable style={[s.sosBtn2, { marginTop: 10, flex: 0 }]} onPress={() => setSos(null)} accessibilityRole="button">
                <Txt style={{ color: '#fff', fontWeight: '800' }}>{t.cancel}</Txt>
              </Pressable>
            </View>
          </View>
        </Modal>

        {/* Баптаулар */}
        <Modal visible={settings} animationType="slide" onRequestClose={() => setSettings(false)}>
          <SafeAreaProvider><Ui.Provider value={ui}><SafeAreaView style={s.root}>
            <ScrollView contentContainerStyle={{ padding: 20 }} keyboardShouldPersistTaps="handled">
              <Txt style={{ fontSize: 28, fontWeight: '800', color: th.accent }}>⚙️ {t.set}</Txt>

              <Txt style={[s.label, s.mt]}>{t.lang}</Txt>
              <View style={s.row}>
                {[['kk', 'Қазақша'], ['ru', 'Русский'], ['en', 'English']].map(([k, l]) => <Seg key={k} s={s} on={lang === k} text={l} onPress={() => setLang(k)} />)}
              </View>

              <Txt style={[s.label, s.mt]}>{t.size}: {Math.round(scale * 100)}%</Txt>
              <View style={s.row}>
                <Seg s={s} text="A−" onPress={() => setScale(x => Math.max(0.9, +(x - 0.1).toFixed(2)))} />
                {[1, 1.25, 1.5, 2].map(v => <Seg key={v} s={s} on={scale === v} text={Math.round(v * 100) + '%'} onPress={() => setScale(v)} />)}
                <Seg s={s} text="A+" onPress={() => setScale(x => Math.min(2, +(x + 0.1).toFixed(2)))} />
              </View>

              <Txt style={[s.label, s.mt]}>{t.font}</Txt>
              <View style={s.row}>
                {FONTS.map(f => (
                  <Pressable key={f.key} onPress={() => setFontKey(f.key)} style={[s.seg, fontKey === f.key && { backgroundColor: th.accent }]} accessibilityRole="button" accessibilityState={{ selected: fontKey === f.key }}>
                    <Text style={{ fontFamily: f.regular, fontSize: 17 * Math.min(scale, 1.5), color: fontKey === f.key ? th.onAccent : th.ink }}>{f.key === 'system' ? t.fontSystem : f.key}</Text>
                  </Pressable>
                ))}
              </View>
              <View style={[s.card, { marginHorizontal: 0, borderColor: th.line }]}><Txt style={{ fontSize: 18 }}>{t.preview}</Txt></View>

              <Txt style={[s.label, s.mt]}>{t.contrast}</Txt>
              <View style={s.row}>
                <Seg s={s} on={contrast} text={t.on} onPress={() => setContrast(true)} />
                <Seg s={s} on={!contrast} text={t.off} onPress={() => setContrast(false)} />
              </View>

              <Txt style={[s.label, s.mt]}>{t.rate}</Txt>
              <View style={s.row}>
                {[0.8, 1, 1.25, 1.5].map(r => <Seg key={r} s={s} on={rate === r} text={r + '×'} onPress={() => setRate(r)} />)}
              </View>

              <Txt style={[s.label, s.mt]}>{t.voice}</Txt>
              <View style={s.row}>
                <Seg s={s} on={aiVoice} text={t.voiceAI} onPress={() => setAiVoice(true)} />
                <Seg s={s} on={!aiVoice} text={t.voicePhone} onPress={() => setAiVoice(false)} />
              </View>
              <Txt style={{ color: th.sub, fontSize: 14, marginTop: 8 }}>{t.voiceNote}</Txt>

              <Txt style={[s.label, s.mt]}>{t.server}</Txt>
              <Input value={server} onChangeText={setServerUrl} autoCapitalize="none" autoCorrect={false} keyboardType="url" placeholder="http://192.168.1.10:8000" />
              <View style={[s.row, { marginTop: 10, alignItems: 'center' }]}>
                <Seg s={s} text={t.check} onPress={checkServer} />
                <Txt style={{ fontWeight: '800' }}>{online === null ? '' : online ? t.ok : t.bad}</Txt>
              </View>

              <Txt style={[s.label, s.mt]}>{t.contact}</Txt>
              <Input value={contact} onChangeText={setContact} placeholder="+7 701 123 45 67" keyboardType="phone-pad" />

              <Txt style={[s.label, s.mt]}>{t.algL}</Txt>
              <Input value={allergens} onChangeText={setAllergens} placeholder={t.algP} />

              <Pressable style={[s.shoot, s.mt]} onPress={() => setSettings(false)} accessibilityRole="button">
                <Txt style={s.shootText}>{t.close}</Txt>
              </Pressable>
            </ScrollView>
          </SafeAreaView></Ui.Provider></SafeAreaProvider>
        </Modal>
      </SafeAreaView>
    </Ui.Provider>
  );
}

function Seg({ s, on, text, onPress }) {
  const { th } = useContext(Ui);
  return (
    <Pressable onPress={onPress} style={[s.seg, on && { backgroundColor: th.accent }]} accessibilityRole="button" accessibilityState={{ selected: !!on }}>
      <Txt style={{ fontWeight: '800', fontSize: 16, color: on ? th.onAccent : th.ink }}>{text}</Txt>
    </Pressable>
  );
}

function makeStyles(th) {
  return StyleSheet.create({
    root: { flex: 1, backgroundColor: th.bg },
    header: { backgroundColor: th.head, paddingHorizontal: 16, paddingTop: 10, paddingBottom: 12, flexDirection: 'row', alignItems: 'center', gap: 10 },
    sosBtn: { minWidth: 70, minHeight: 54, borderRadius: 14, backgroundColor: RED, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 10 },
    setBtn: { width: 54, height: 54, borderRadius: 14, borderWidth: 3, alignItems: 'center', justifyContent: 'center' },
    camWrap: { height: 330, margin: 14, borderRadius: 20, overflow: 'hidden', backgroundColor: '#111', borderWidth: 3, borderColor: th.line },
    overlay: { ...StyleSheet.absoluteFillObject, backgroundColor: 'rgba(0,0,0,.45)', alignItems: 'center', justifyContent: 'center', padding: 20 },
    overlayText: { color: '#FFD400', fontSize: 21, fontWeight: '800', marginTop: 10, textAlign: 'center' },
    arrow: { position: 'absolute', alignSelf: 'center', top: '40%', fontSize: 64 },
    liveDot: { position: 'absolute', top: 14, alignSelf: 'center', backgroundColor: RED, borderRadius: 99, paddingHorizontal: 12, paddingVertical: 4 },
    hint: { position: 'absolute', bottom: 12, alignSelf: 'center', backgroundColor: 'rgba(0,0,0,.55)', paddingHorizontal: 10, paddingVertical: 4, borderRadius: 99 },
    mode: { minHeight: 92, borderRadius: 16, borderWidth: 3, borderColor: th.line, backgroundColor: th.card, alignItems: 'center', justifyContent: 'center', padding: 6 },
    pad: { paddingHorizontal: 14, marginTop: 14 },
    row: { flexDirection: 'row', gap: 10, flexWrap: 'wrap' },
    label: { fontWeight: '800', fontSize: 17, marginBottom: 8 },
    shoot: { minHeight: 72, borderRadius: 18, backgroundColor: th.accent, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 16, paddingVertical: 8 },
    shootText: { color: th.onAccent, fontSize: 22, fontWeight: '800', textAlign: 'center' },
    btn2: { flex: 1, minHeight: 60, borderRadius: 16, borderWidth: 3, borderColor: th.line, alignItems: 'center', justifyContent: 'center', paddingHorizontal: 10, paddingVertical: 6 },
    btn2Text: { fontSize: 16, fontWeight: '800', textAlign: 'center' },
    mic: { minHeight: 68, borderRadius: 18, borderWidth: 3, borderColor: th.line, backgroundColor: th.card, alignItems: 'center', justifyContent: 'center', padding: 10 },
    card: { margin: 14, marginTop: 16, padding: 18, borderRadius: 20, backgroundColor: th.card, borderWidth: 3, borderColor: 'transparent' },
    alert: { backgroundColor: RED, borderRadius: 12, padding: 12, marginBottom: 10 },
    bar: { height: 12, borderRadius: 99, overflow: 'hidden', marginTop: 6 },
    sendBtn: { width: 60, minHeight: 56, borderRadius: 14, backgroundColor: th.accent, alignItems: 'center', justifyContent: 'center' },
    chips: { flexDirection: 'row', flexWrap: 'wrap', gap: 8, marginTop: 10 },
    chip: { minHeight: 44, borderRadius: 99, borderWidth: 2, borderColor: th.line, paddingHorizontal: 14, justifyContent: 'center' },
    hist: { borderLeftWidth: 5, borderLeftColor: th.accent, paddingLeft: 10, paddingVertical: 6, marginBottom: 8 },
    mt: { marginTop: 22 },
    seg: { minHeight: 50, minWidth: 64, borderRadius: 12, borderWidth: 3, borderColor: th.line, paddingHorizontal: 12, paddingVertical: 6, justifyContent: 'center', alignItems: 'center' },
    sosBack: { flex: 1, backgroundColor: 'rgba(0,0,0,.8)', justifyContent: 'center', padding: 18 },
    sosCard: { backgroundColor: '#181818', borderRadius: 22, padding: 20, borderWidth: 3, borderColor: RED },
    sosMsg: { color: '#fff', fontSize: 17, lineHeight: 25, marginVertical: 14, backgroundColor: '#2A2A2A', padding: 12, borderRadius: 12 },
    sosBtn2: { flex: 1, minHeight: 56, borderRadius: 14, backgroundColor: '#333', alignItems: 'center', justifyContent: 'center', padding: 8 },
  });
}
