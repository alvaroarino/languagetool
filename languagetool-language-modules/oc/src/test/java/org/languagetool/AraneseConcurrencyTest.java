package org.languagetool;

import org.languagetool.language.AbstractLanguageConcurrencyTest;
import org.languagetool.language.Aranese;

public class AraneseConcurrencyTest extends AbstractLanguageConcurrencyTest {

  @Override
  protected Language createLanguage() {
    return new Aranese();
  }

  @Override
  protected String createSampleText() {
    return "Eth gojat pòrte era husta en·hilar damb fòrça atencion.";
  }
}
