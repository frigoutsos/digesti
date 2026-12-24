//
//  CalendarUIKitView.swift
//
//  UIKitView representation for the Calendar object, which allows for date-based decorations.
//
import SwiftUI
import UIKit

struct CalendarUIKitView: UIViewRepresentable {
    
    @Binding var selectedDate: Date?
    var episodeDays: Set<Date>
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeUIView(context: Context) -> UICalendarView {
        let calendarView = UICalendarView()
        calendarView.delegate = context.coordinator
        calendarView.tintColor = UIColor(Color.accent)
        calendarView.backgroundColor = .clear
        let selectionBehavior = UICalendarSelectionSingleDate(delegate: context.coordinator)
        context.coordinator.selectionBehavior = selectionBehavior
        calendarView.selectionBehavior = selectionBehavior
        
        calendarView.setContentHuggingPriority(.required, for: .vertical)
        calendarView.setContentCompressionResistancePriority(.required, for: .vertical)
        
        return calendarView
    }
    
    func updateUIView(_ uiView: UICalendarView, context: Context) {
        context.coordinator.parent = self

        if selectedDate == nil, context.coordinator.selectionBehavior?.selectedDate != nil {
            context.coordinator.selectionBehavior?.setSelected(nil, animated: false)
        }

        let calendar = Calendar.current
        let updatedEpisodeDays = Set(episodeDays.map { calendar.startOfDay(for: $0) })
        let changedDays = context.coordinator.decoratedEpisodeDays.symmetricDifference(updatedEpisodeDays)
        context.coordinator.decoratedEpisodeDays = updatedEpisodeDays

        if !changedDays.isEmpty {
            let components = changedDays.map {
                calendar.dateComponents([.year, .month, .day], from: $0)
            }
            uiView.reloadDecorations(forDateComponents: components, animated: true)
        }
    }
    
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UICalendarView, context: Context) -> CGSize? {
        let width = proposal.width ?? UIView.layoutFittingExpandedSize.width
        let fitting = uiView.sizeThatFits(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height))
        return CGSize(width: width, height: fitting.height)
    }
    
    class Coordinator: NSObject, UICalendarViewDelegate, UICalendarSelectionSingleDateDelegate {
        var parent: CalendarUIKitView
        var selectionBehavior: UICalendarSelectionSingleDate?
        var decoratedEpisodeDays: Set<Date> = []
        
        init(_ parent: CalendarUIKitView) {
            self.parent = parent
        }
        
        func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate dateComponents: DateComponents?) {
            guard let components = dateComponents,
                  let date = Calendar.current.date(from: components) else { return }
            
            parent.selectedDate = date
        }
        
        func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
            guard let date = Calendar.current.date(from: dateComponents) else { return nil }
            
            let startOfDay = Calendar.current.startOfDay(for: date)
            
            if parent.episodeDays.contains(startOfDay) {
                return .default(color: UIColor(Color.accent), size: .large)
            }
            
            return nil
        }
    }
}
