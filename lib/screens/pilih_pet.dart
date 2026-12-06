import 'package:flutter/material.dart';

import '../art/art.dart';
import '../core/util.dart';
import '../theme.dart';
import '../widgets/common.dart';

const kSpeciesOrder = ['kucing', 'kelinci', 'anjing', 'penguin', 'beruang', 'rubah', 'unicorn'];

/// Langkah 2: pembuat kode memilih hewan.
class PilihPetScreen extends StatelessWidget {
  const PilihPetScreen({super.key, required this.species, required this.onChanged, required this.onNext});
  final String species;
  final ValueChanged<String> onChanged;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final s = SessionScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          const StepBar(step: 2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Langkah 2 dari 3', style: inter(13, color: C.muted)),
                const SizedBox(height: 2),
                Text('Pilih hewan kalian', style: fredoka(28, w: FontWeight.w700)),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(color: C.lav, borderRadius: BorderRadius.circular(28)),
                  child: Column(children: [
                    PetView(species: species, size: 140),
                    const SizedBox(height: 6),
                    Text(speciesNames[species] ?? '', style: fredoka(22)),
                    const SizedBox(height: 6),
                    Text(speciesTraits[species] ?? '', style: inter(13, color: C.sub), textAlign: TextAlign.center),
                  ]),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.82,
                  children: [
                    for (final id in kSpeciesOrder)
                      Semantics(
                        button: true,
                        selected: id == species,
                        label: speciesNames[id],
                        child: GestureDetector(
                          onTap: () => onChanged(id),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
                            decoration: BoxDecoration(
                              color: id == species ? Colors.white : const Color(0xFFFBFAFE),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: id == species ? C.primary : C.lav, width: 2),
                            ),
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              PetView(species: id, size: 56),
                              const SizedBox(height: 4),
                              Text(speciesNames[id] ?? '',
                                  textAlign: TextAlign.center, style: inter(11, w: FontWeight.w600, height: 1.2)),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    const Icon(Icons.info_outline_rounded, color: C.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Kamu yang bikin kode, jadi kamu yang pilih. ${s.partnerName} bakal langsung ketemu hewan pilihanmu.',
                          style: inter(13, height: 1.35)),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: PrimaryButton(label: 'Lanjut dengan ${speciesNames[species]}', onPressed: onNext, height: 52),
          ),
        ]),
      ),
    );
  }
}
