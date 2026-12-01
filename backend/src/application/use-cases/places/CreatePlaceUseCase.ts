import { PlacePort } from '../../../domain/PlacePort';
import { Place } from '../../../domain/Place';

export class CreatePlaceUseCase {
  constructor(private placePort: PlacePort) {}

  async execute(placeData: Omit<Place, 'id_lugar'>): Promise<Place> {
    return this.placePort.create(placeData);
  }
}
