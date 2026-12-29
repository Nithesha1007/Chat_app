import 'package:flutter/material.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';

class CanvasTemplate {
  const CanvasTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
}

class CanvasTemplates {
  CanvasTemplates._();

  static const all = [
    CanvasTemplate(
      id: 'blank',
      title: 'Blank canvas',
      subtitle: 'Start fresh with an open 3000x3000 board',
      icon: Icons.crop_square_rounded,
    ),
    CanvasTemplate(
      id: 'trip',
      title: 'Trip planning',
      subtitle: 'Places, Budget, Route & Packing columns',
      icon: Icons.flight_takeoff_rounded,
    ),
    CanvasTemplate(
      id: 'study',
      title: 'Study planning',
      subtitle: 'Topics, schedule & key takeaways',
      icon: Icons.menu_book_rounded,
    ),
    CanvasTemplate(
      id: 'project',
      title: 'Project brainstorming',
      subtitle: 'Central mind map with subtopics',
      icon: Icons.hub_outlined,
    ),
    CanvasTemplate(
      id: 'birthday',
      title: 'Birthday planning',
      subtitle: 'Guests, cake, venue & gifts',
      icon: Icons.cake_outlined,
    ),
    CanvasTemplate(
      id: 'daily',
      title: 'Daily task board',
      subtitle: 'To do, Doing & Done columns',
      icon: Icons.view_column_outlined,
    ),
  ];

  static (List<StickyNote>, List<MindNode>) seedFor(String templateId) {
    switch (templateId) {
      case 'trip':
        return (
          const [
            StickyNote(
              id: 't1',
              text: 'PLACES',
              colorIndex: 1,
              x: 80,
              y: 80,
              h: 72,
              pinned: true,
              authorId: 'me',
            ),
            StickyNote(
              id: 't2',
              text: 'Botanical Garden & Lake',
              colorIndex: 0,
              x: 80,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 't3',
              text: 'Doddabetta Peak sunrise',
              colorIndex: 0,
              x: 80,
              y: 320,
              authorId: 'me',
            ),
            StickyNote(
              id: 't4',
              text: 'BUDGET',
              colorIndex: 1,
              x: 280,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 't5',
              text: 'Stay: ₹3,500 / night',
              colorIndex: 3,
              x: 280,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 't6',
              text: 'Fuel & food: ₹4,000',
              colorIndex: 3,
              x: 280,
              y: 320,
              authorId: 'me',
            ),
            StickyNote(
              id: 't7',
              text: 'ROUTE',
              colorIndex: 1,
              x: 480,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 't8',
              text: 'Start 5:30 AM via NH',
              colorIndex: 5,
              x: 480,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 't9',
              text: 'Breakfast stop at 8 AM',
              colorIndex: 5,
              x: 480,
              y: 320,
              authorId: 'me',
            ),
            StickyNote(
              id: 't10',
              text: 'PACKING',
              colorIndex: 1,
              x: 680,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 't11',
              text: 'Sweaters & rain jacket',
              colorIndex: 4,
              x: 680,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 't12',
              text: 'Power bank & camera',
              colorIndex: 4,
              x: 680,
              y: 320,
              authorId: 'me',
            ),
          ],
          const [],
        );
      case 'daily':
        return (
          const [
            StickyNote(
              id: 'd1',
              text: 'TO DO',
              colorIndex: 1,
              x: 80,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 'd2',
              text: 'Finish design review',
              colorIndex: 0,
              x: 80,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 'd3',
              text: 'DOING',
              colorIndex: 1,
              x: 290,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 'd4',
              text: 'Build CanvasChat editor',
              colorIndex: 2,
              x: 290,
              y: 170,
              authorId: 'me',
            ),
            StickyNote(
              id: 'd5',
              text: 'DONE',
              colorIndex: 1,
              x: 500,
              y: 80,
              h: 72,
              authorId: 'me',
            ),
            StickyNote(
              id: 'd6',
              text: 'Set up Secret space',
              colorIndex: 3,
              x: 500,
              y: 170,
              authorId: 'me',
            ),
          ],
          const [],
        );
      case 'project':
        return (
          const [],
          const [
            MindNode(id: 'm1', text: 'Main Idea', x: 340, y: 260, colorIndex: 1),
            MindNode(
                id: 'm2',
                text: 'Users',
                parentId: 'm1',
                x: 160,
                y: 140,
                colorIndex: 0),
            MindNode(
                id: 'm3',
                text: 'Features',
                parentId: 'm1',
                x: 520,
                y: 140,
                colorIndex: 3),
            MindNode(
                id: 'm4',
                text: 'Timeline',
                parentId: 'm1',
                x: 520,
                y: 380,
                colorIndex: 5),
          ],
        );
      case 'study':
        return (
          const [
            StickyNote(
              id: 's1',
              text: 'Chapter 1: Core Concepts',
              colorIndex: 1,
              x: 100,
              y: 100,
              pinned: true,
              authorId: 'me',
            ),
            StickyNote(
              id: 's2',
              text: 'Practice 10 problems today',
              colorIndex: 0,
              x: 300,
              y: 100,
              authorId: 'me',
            ),
          ],
          const [],
        );
      case 'birthday':
        return (
          const [
            StickyNote(
              id: 'b1',
              text: 'Cake & Candles 🎂',
              colorIndex: 4,
              x: 100,
              y: 100,
              pinned: true,
              authorId: 'me',
            ),
            StickyNote(
              id: 'b2',
              text: 'Invite 12 friends',
              colorIndex: 1,
              x: 300,
              y: 100,
              authorId: 'me',
            ),
          ],
          const [],
        );
      default:
        return (const [], const []);
    }
  }
}
