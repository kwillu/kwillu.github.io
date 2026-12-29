// Liten VST3-vert: laster et program slik en DAW gjoer, spiller lyd og viser vinduet
#include <juce_audio_utils/juce_audio_utils.h>
extern void capAll(const char*);
using namespace juce;
struct App : JUCEApplication {
    const String getApplicationName() override { return "verthost"; } const String getApplicationVersion() override { return "1"; }
    struct Win : DocumentWindow { Win(const String& n) : DocumentWindow(n, Colours::black, allButtons) { setUsingNativeTitleBar(false); } };
    AudioPluginFormatManager fm; std::unique_ptr<AudioPluginInstance> p; std::unique_ptr<Win> w; FILE* log = nullptr; int fails = 0;
    void chk(bool ok, const String& n) { fprintf(log, "%s %s\n", ok ? "OK  " : "FEIL", n.toRawUTF8()); fflush(log); fails += ! ok; }
    void initialise(const String&) override {
        auto a = getCommandLineParameterArray(); log = fopen(a[1].toRawUTF8(), "w"); fm.addFormat(new VST3PluginFormat());
        OwnedArray<PluginDescription> d; fm.getFormat(0)->findAllTypesForFile(d, a[0]); chk(d.size() == 1, "skanning: " + (d.size() ? d[0]->name + " / " + d[0]->category : String("ingen")));
        if (d.isEmpty()) { finish(); return; } String err; p = fm.createPluginInstance(*d[0], 48000, 512, err); chk(p != nullptr, "opprettet " + err); if (! p) { finish(); return; }
        p->prepareToPlay(48000, 512); Thread::sleep(5000); AudioBuffer<float> b(jmax(2, p->getTotalNumOutputChannels()), 512); float pk = 0; bool fin = true; Random r(1); double t0 = Time::getMillisecondCounterHiRes();
        for (int i = 0; i < 400; ++i) { MidiBuffer m; if (i == 2) for (int n : { 48, 60, 64, 67 }) m.addEvent(MidiMessage::noteOn(1, n, (uint8) 100), 7);
            b.clear(); if (! d[0]->isInstrument) for (int c = 0; c < 2; ++c) for (int s = 0; s < 512; ++s) b.setSample(c, s, r.nextFloat() * 0.4f - 0.2f);
            p->processBlock(b, m); pk = jmax(pk, b.getMagnitude(0, 512)); for (int s = 0; s < 512; ++s) fin &= std::isfinite(b.getSample(0, s)); }
        chk(pk > 0.05f && pk < 3 && fin, "lyd, topp " + String(pk, 2) + ", tid " + String((Time::getMillisecondCounterHiRes() - t0) / 42.67, 1) + " % av en kjerne");
        MemoryBlock mb; p->getStateInformation(mb); p->setStateInformation(mb.getData(), (int) mb.getSize()); chk(mb.getSize() > 50, "tilstand " + String((int) mb.getSize()) + " byte"); chk(p->getParameters().size() > 5, String(p->getParameters().size()) + " parametere");
        for (int k = 0; k < 5; ++k) { std::unique_ptr<AudioProcessorEditor> e(p->createEditor()); if (! e) chk(false, "vindu"); }
        w = std::make_unique<Win>(d[0]->name); auto* e = p->createEditorIfNeeded(); chk(e != nullptr, "vindu"); if (e) { chk(e->getWidth() > 300, "stoerrelse " + String(e->getWidth()) + "x" + String(e->getHeight())); w->setContentOwned(e, true); w->setTopLeftPosition(0, 0); w->setVisible(true); }
        Timer::callAfterDelay(6000, [this, a] { capAll(a[2].toRawUTF8()); w = nullptr; chk(true, "vindu lukket"); p = nullptr; chk(true, "lastet ut"); finish(); });
    }
    void finish() { fprintf(log, "FERDIG %d feil\n", fails); fclose(log); quit(); }
    void shutdown() override { w = nullptr; p = nullptr; }
};
START_JUCE_APPLICATION(App)
