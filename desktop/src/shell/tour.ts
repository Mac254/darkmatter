import { reactive } from 'vue'

const seenKey = 'darkmatter.tour'

export const tour = reactive({ requests: 0, wanted: localStorage.getItem(seenKey) !== 'seen' })

export const markTourSeen = () => localStorage.setItem(seenKey, 'seen')

export const startTour = () => {
  tour.requests += 1
  tour.wanted = true
}
