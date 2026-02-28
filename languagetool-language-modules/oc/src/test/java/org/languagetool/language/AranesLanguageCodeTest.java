/* LanguageTool, a natural language style checker
 * Copyright (C) 2026 Alvaro Ariño Cabau
 *
 * This library is free software; you can redistribute it and/or
 * modify it under the terms of the GNU Lesser General Public
 * License as published by the Free Software Foundation; either
 * version 2.1 of the License, or (at your option) any later version.
 *
 * This library is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
 * Lesser General Public License for more details.
 *
 * You should have received a copy of the GNU Lesser General Public
 * License along with this library; if not, write to the Free Software
 * Foundation, Inc., 51 Franklin St, Fifth Floor, Boston, MA  02110-1301
 * USA
 */
package org.languagetool.language;

import org.junit.Test;
import org.languagetool.Language;
import org.languagetool.Languages;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

public class AranesLanguageCodeTest {

  @Test
  public void testOcResolvesAranes() {
    Language language = Languages.getLanguageForShortCode("oc");
    assertTrue(language instanceof Aranes);
    assertEquals("oc-ES-aranes", language.getShortCodeWithCountryAndVariant());
  }

  @Test
  public void testOcEsResolvesAranes() {
    Language language = Languages.getLanguageForShortCode("oc-ES");
    assertTrue(language instanceof Aranes);
    assertEquals("oc-ES-aranes", language.getShortCodeWithCountryAndVariant());
  }

  @Test
  public void testOcEsAranesResolvesAranes() {
    Language language = Languages.getLanguageForShortCode("oc-ES-aranes");
    assertTrue(language instanceof Aranes);
    assertEquals("oc-ES-aranes", language.getShortCodeWithCountryAndVariant());
  }

  @Test(expected = IllegalArgumentException.class)
  public void testOcAranesUnsupported() {
    Languages.getLanguageForShortCode("oc-aranes");
  }
}
