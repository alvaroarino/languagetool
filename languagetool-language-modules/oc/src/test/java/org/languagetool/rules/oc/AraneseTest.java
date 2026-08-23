package org.languagetool.rules.oc;

import org.junit.Test;
import org.languagetool.Language;
import org.languagetool.language.Aranese;

import static org.junit.Assert.assertEquals;

public class AraneseTest {

  @Test
  public void testLanguageCode() {
    Language language = new Aranese();
    assertEquals("oc", language.getShortCode());
    assertEquals("aranes", language.getVariant());
    assertEquals("oc-ES-aranes", language.getShortCodeWithCountryAndVariant());
  }
}
