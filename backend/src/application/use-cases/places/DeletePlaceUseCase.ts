import { PlacePort } from '../../../domain/PlacePort';

export class DeletePlaceUseCase {
  constructor(private placePort: PlacePort) {}

  async execute(id: number): Promise<boolean> {
    return this.placePort.delete(id);
  }
}
