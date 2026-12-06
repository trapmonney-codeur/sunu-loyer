import 'package:flutter/material.dart';

/// Ouvre une boîte de dialogue qui demande un motif (5 caractères minimum).
/// Renvoie le motif saisi, ou null si l'administrateur annule.
Future<String?> demanderMotif(
  BuildContext context, {
  required String titre,
  required String explication,
  required String libelleAction,
  required List<String> suggestions,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogueMotif(
      titre: titre,
      explication: explication,
      libelleAction: libelleAction,
      suggestions: suggestions,
    ),
  );
}

/// Le cas d'origine : refuser une annonce en attente.
Future<String?> demanderMotifRefus(BuildContext context) {
  return demanderMotif(
    context,
    titre: "Refuser l'annonce",
    explication:
        'Le propriétaire verra ce motif et pourra corriger son annonce.',
    libelleAction: 'Refuser',
    suggestions: const [
      'Photos non conformes',
      'Informations incomplètes',
      'Prix incohérent',
      'Annonce en double',
      'Contenu inapproprié',
    ],
  );
}

class _DialogueMotif extends StatefulWidget {
  const _DialogueMotif({
    required this.titre,
    required this.explication,
    required this.libelleAction,
    required this.suggestions,
  });

  final String titre;
  final String explication;
  final String libelleAction;
  final List<String> suggestions;

  @override
  State<_DialogueMotif> createState() => _DialogueMotifState();
}

class _DialogueMotifState extends State<_DialogueMotif> {
  final _controller = TextEditingController();
  String? _erreur;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirmer() {
    final motif = _controller.text.trim();
    if (motif.length < 5) {
      setState(() => _erreur = 'Indiquez un motif (5 caractères minimum)');
      return;
    }
    Navigator.of(context).pop(motif);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titre),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.explication),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: widget.suggestions
                  .map(
                    (suggestion) => ActionChip(
                      label: Text(suggestion),
                      onPressed: () => setState(() {
                        _controller.text = suggestion;
                        _erreur = null;
                      }),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Motif',
                errorText: _erreur,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(onPressed: _confirmer, child: Text(widget.libelleAction)),
      ],
    );
  }
}
