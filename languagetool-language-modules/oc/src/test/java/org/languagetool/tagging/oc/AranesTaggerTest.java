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
package org.languagetool.tagging.oc;

import org.junit.Test;
import org.languagetool.AnalyzedTokenReadings;

import java.io.IOException;
import java.util.Collections;
import java.util.List;

import static org.junit.Assert.assertTrue;

public class AranesTaggerTest {

  private final AranesTagger tagger = new AranesTagger();

  @Test
  public void testBasicTags() throws IOException {
    List<AnalyzedTokenReadings> readings = tagger.tag(List.of("eth", "ei", "un", "exemple"));

    assertTrue(readings.get(0).hasPosTagAndLemma("DA0MS0", "eth"));
    assertTrue(readings.get(1).hasPosTagAndLemma("VMIP1S0", "èster"));
    assertTrue(readings.get(1).hasPosTagAndLemma("VMIP3S0", "èster"));
    assertTrue(readings.get(2).hasPosTagAndLemma("DI0MS0", "un"));
    assertTrue(readings.get(3).hasPosTagAndLemma("NCMS000", "exemple"));
  }

  @Test
  public void testExpandedLexiconTags() throws IOException {
    List<AnalyzedTokenReadings> readings = tagger.tag(List.of("quarantena", "afanar"));

    assertTrue(readings.get(0).hasPosTagAndLemma("NCCS000", "quarantena"));
    assertTrue(readings.get(1).hasPosTagAndLemma("VMN0000", "afanar"));
  }

  @Test
  public void testTypographicApostropheFallback() throws IOException {
    List<AnalyzedTokenReadings> readings = tagger.tag(Collections.singletonList("d’hora"));
    assertTrue(readings.get(0).hasPosTagAndLemma("RG", "d'hora"));
  }
}
