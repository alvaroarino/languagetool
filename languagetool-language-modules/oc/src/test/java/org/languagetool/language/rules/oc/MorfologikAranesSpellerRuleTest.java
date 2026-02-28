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
package org.languagetool.language.rules.oc;

import org.junit.Test;
import org.languagetool.JLanguageTool;
import org.languagetool.TestTools;
import org.languagetool.language.Aranes;
import org.languagetool.rules.RuleMatch;

import java.io.IOException;
import java.util.Collections;
import java.util.List;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

public class MorfologikAranesSpellerRuleTest {

  @Test
  public void testMorfologikSpeller() throws IOException {
    Aranes language = new Aranes();
    MorfologikAranesSpellerRule rule = new MorfologikAranesSpellerRule(
      TestTools.getMessages("en"), language, null, Collections.emptyList()
    );
    JLanguageTool lt = new JLanguageTool(language);

    assertEquals(0, rule.match(lt.getAnalyzedSentence("aranés")).length);
    assertEquals(0, rule.match(lt.getAnalyzedSentence("consciéncia")).length);
    assertEquals(0, rule.match(lt.getAnalyzedSentence("d'aran")).length);
    assertEquals(0, rule.match(lt.getAnalyzedSentence("dequipar")).length);

    RuleMatch[] accentMatches = rule.match(lt.getAnalyzedSentence("aranéss"));
    assertEquals(1, accentMatches.length);
    List<String> accentSuggestions = accentMatches[0].getSuggestedReplacements();
    assertTrue(!accentSuggestions.isEmpty());
    assertTrue(accentSuggestions.contains("aranés"));

    RuleMatch[] typoMatches = rule.match(lt.getAnalyzedSentence("consciénca"));
    assertEquals(1, typoMatches.length);
    List<String> typoSuggestions = typoMatches[0].getSuggestedReplacements();
    assertTrue(!typoSuggestions.isEmpty());

    RuleMatch[] exempleMatches = rule.match(lt.getAnalyzedSentence("esemple"));
    assertEquals(1, exempleMatches.length);
    List<String> exempleSuggestions = exempleMatches[0].getSuggestedReplacements();
    assertTrue(exempleSuggestions.contains("exemple"));
    assertTrue(!exempleSuggestions.contains("dsemple"));
    assertTrue(!exempleSuggestions.contains("ksemple"));
    assertTrue(!exempleSuggestions.contains("semple"));

    assertEquals(0, rule.match(lt.getAnalyzedSentence("aranes")).length);
    assertEquals(0, rule.match(lt.getAnalyzedSentence("consciencia")).length);

    RuleMatch[] prohibitedMatches = rule.match(lt.getAnalyzedSentence("dsemple"));
    assertEquals(1, prohibitedMatches.length);
  }
}
